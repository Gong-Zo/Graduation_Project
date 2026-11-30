/// 국내 동반견 허용·지정 맹견 제외가 이름 기준으로 맞는지.
import 'package:flutter_application_1/data/dog_breed.dart';
import 'package:flutter_application_1/data/korea_companion_breeds.dart';
import 'package:flutter_test/flutter_test.dart';

DogBreed breed(String name) => DogBreed(
  name: name,
  imageLink: '',
  energy: 3,
  barking: 2,
  shedding: 2,
  grooming: 2,
  trainability: 3,
);

void main() {
  test('한국에서 흔한 동반견은 남기고 지정 맹견·희귀견은 뺀다', () {
    final kept = keepKoreaCompanionBreeds([
      breed('Maltese'),
      breed('Toy Poodle'),
      breed('Jindo'),
      breed('Rottweiler'),
      breed('American Pit Bull Terrier'),
      breed('Afghan Hound'),
      breed('Caucasian Shepherd Dog'),
    ]);

    expect(
      kept.map((item) => item.name),
      ['Maltese', 'Toy Poodle', 'Jindo'],
    );
  });

  test('브로홀머와 나폴리탄 마스티프는 국내 동반견이 아니다', () {
    expect(isKoreaCompanionBreed('Broholmer'), isFalse);
    expect(isKoreaCompanionBreed('Neapolitan Mastiff'), isFalse);
  });

  test('지정 맹견 계열 이름은 동반견으로 보지 않는다', () {
    expect(isKoreaCompanionBreed('Rottweiler'), isFalse);
    expect(isDesignatedDangerousDog('American Staffordshire Terrier'), isTrue);
    expect(isKoreaCompanionBreed('French Bulldog'), isTrue);
  });
}
