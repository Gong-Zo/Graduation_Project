/// 견종 상세정보에 Open Dog Registry 사진과 보호동물 사진이 붙는지.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/abandonment_api_client.dart';
import 'package:flutter_application_1/data/breed_match.dart';
import 'package:flutter_application_1/data/dog_breed.dart';
import 'package:flutter_application_1/data/open_dog_registry_client.dart';
import 'package:flutter_application_1/diagnosis/care_profile.dart';
import 'package:flutter_application_1/ui/preparation/breed_detail_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _maltese = DogBreed(
  name: 'Maltese',
  imageLink: '',
  energy: 3,
  barking: 2,
  shedding: 1,
  grooming: 3,
  trainability: 4,
);

bool _isNetworkImage(Widget widget, String urlPart) {
  return widget is Image &&
      widget.image is NetworkImage &&
      (widget.image as NetworkImage).url.contains(urlPart);
}

void main() {
  testWidgets('상세정보에 견종 사진과 보호동물 사진이 보인다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final registry = OpenDogRegistryClient(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': [
              {
                'id': 'maltese',
                'general': {
                  'name': 'Maltese',
                  'shortDescription': 'A small companion dog.',
                },
                'images': {
                  'small': {
                    'studio': 'https://example.com/maltese/studio.jpg',
                  },
                },
              },
            ],
          }),
          200,
        );
      }),
    );
    final abandonment = AbandonmentApiClient(
      serviceKey: 'test-key',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'response': {
              'header': {'resultCode': '00'},
              'body': {
                'items': {
                  'item': {
                    'noticeNo': 'N-1',
                    'kindNm': '[개] 말티즈',
                    'age': '2024(년생)',
                    'sexCd': 'F',
                    'processState': '보호중',
                    'careNm': '햇살 보호소',
                    'careAddr': '서울시',
                    'popfile1': 'https://example.com/rescue-maltese.jpg',
                    'happenDt': '20261120',
                  },
                },
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BreedDetailSheet(
            breed: _maltese,
            preference: BreedPreference.fromProfile(
              const CareProfile(
                housingType: HousingType.apartment,
                petPolicy: PetPolicy.allowed,
                walkAccess: true,
                noiseSensitive: false,
                absenceHours: 6,
                careMinutes: 70,
                outingDaysPerWeek: 3,
                monthlyBudgetKrw: 200000,
                canCoverInitialCost: true,
                emergencyFund: EmergencyFund.ready,
                incomeShockCapacity: IncomeShockCapacity.canMaintain,
                hasLongTermPlan: true,
                hasCareContinuity: true,
                allergy: AllergyLevel.none,
              ),
            ),
            openUrl: (_) async => true,
            registry: registry,
            abandonmentApi: abandonment,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('견종 사진 · Open Dog Registry'),
      findsOneWidget,
    );
    expect(find.text('이 사진에 비춰 설명 듣기'), findsOneWidget);
    expect(find.text('카메라로 이 친구 만나기'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => _isNetworkImage(w, 'maltese/studio.jpg')),
      findsWidgets,
    );
    expect(find.text('지금 보호 중인 같은 견종'), findsOneWidget);
    expect(find.text('[개] 말티즈'), findsOneWidget);
    expect(find.textContaining('햇살 보호소'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => _isNetworkImage(w, 'rescue-maltese.jpg')),
      findsOneWidget,
    );
  });
}
