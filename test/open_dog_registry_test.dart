/// Open Dog Registry JSON·견종 이름 맞춤·보호동물 필터.
import 'dart:convert';

import 'package:flutter_application_1/data/open_dog_registry.dart';
import 'package:flutter_application_1/data/open_dog_registry_client.dart';
import 'package:flutter_application_1/data/rescued_breed_match.dart';
import 'package:flutter_application_1/data/rescued_dog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _sampleRegistry = {
  'status': 'success',
  'data': [
    {
      'id': 'golden-retriever',
      'general': {
        'name': 'Golden Retriever',
        'shortDescription': 'A friendly sporting dog.',
      },
      'images': {
        'small': {
          'studio': 'https://example.com/golden/small/studio.jpg',
          'indoors': 'https://example.com/golden/small/indoors.jpg',
          'outdoors': 'https://example.com/golden/small/outdoors.jpg',
        },
        'large': {
          'studio': 'https://example.com/golden/large/studio.png',
        },
      },
    },
    {
      'id': 'standard-poodle',
      'general': {'name': 'Standard Poodle', 'shortDescription': ''},
      'images': {
        'small': {'studio': 'https://example.com/poodle/studio.jpg'},
      },
    },
  ],
};

RescuedDog _dog(
  String breed, {
  String image = '',
  String address = '서울특별시 강남구',
  String notice = '',
}) {
  return RescuedDog(
    noticeNo: notice.isEmpty ? 'n-$breed' : notice,
    breedName: breed,
    age: '2024(년생)',
    sex: 'M',
    processState: '보호중',
    shelterName: '테스트 보호소',
    shelterAddress: address,
    imageUrl: image,
    foundDate: '20261120',
  );
}

void main() {
  test('레지스트리 JSON에서 스튜디오 사진을 앞에 둔다', () {
    final breeds = parseOpenDogRegistry(jsonEncode(_sampleRegistry));
    expect(breeds, hasLength(2));
    expect(breeds.first.name, 'Golden Retriever');
    expect(breeds.first.primaryPhoto, 'https://example.com/golden/small/studio.jpg');
    expect(breeds.first.photoUrls.first, contains('studio.jpg'));
  });

  test('푸들은 Standard Poodle 항목과 맞는다', () {
    final breeds = parseOpenDogRegistry(jsonEncode(_sampleRegistry));
    expect(matchOpenDogBreed(breeds, 'Poodle')?.id, 'standard-poodle');
    expect(matchOpenDogBreed(breeds, 'Golden Retriever')?.id, 'golden-retriever');
  });

  test('클라이언트는 한 번만 요청하고 이름을 찾는다', () async {
    var calls = 0;
    final client = OpenDogRegistryClient(
      client: MockClient((_) async {
        calls += 1;
        return http.Response(jsonEncode(_sampleRegistry), 200);
      }),
    );
    expect(await client.primaryPhotoFor('Golden Retriever'), contains('studio.jpg'));
    expect(await client.primaryPhotoFor('Poodle'), contains('poodle'));
    expect(calls, 1);
  });

  test('믹스견은 특정 견종으로 치지 않고 한글 견종명만 남긴다', () {
    final dogs = [
      _dog('[개] 골든 리트리버', image: 'https://example.com/a.jpg'),
      _dog('믹스견', image: 'https://example.com/mix.jpg'),
      _dog('[개] 푸들'),
    ];
    expect(
      filterRescuedDogsForBreed(dogs, 'Golden Retriever').single.breedName,
      '[개] 골든 리트리버',
    );
    expect(filterRescuedDogsForBreed(dogs, 'Poodle').single.breedName, '[개] 푸들');
    expect(rescuedDogMatchesBreed(_dog('믹스견'), 'Maltese'), isFalse);
  });

  test('여러 추천 견종과 집 근처 주소만 남긴다', () {
    final dogs = [
      _dog('[개] 푸들', notice: 'a', address: '서울특별시 강남구'),
      _dog('[개] 말티즈', notice: 'b', address: '부산광역시 해운대구'),
      _dog('믹스견', notice: 'c', address: '서울특별시 강남구'),
    ];
    final nearby = filterRescuedDogsForBreeds(
      dogs,
      ['Poodle', 'Maltese'],
      sidoName: '서울특별시',
      sigunguName: '강남구',
    );
    expect(nearby.single.noticeNo, 'a');
    expect(
      rescuedDogInRegion(
        _dog('푸들', address: '서울특별시 강남구'),
        sidoName: '서울특별시',
        sigunguName: '강남구',
      ),
      isTrue,
    );
  });
}
