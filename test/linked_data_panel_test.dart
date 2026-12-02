/// 추천 목록에 희귀 대형견이 안 뜨는지. 스크린샷의 브로홀머·마스티프 케이스.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/abandonment_api_client.dart';
import 'package:flutter_application_1/data/dogs_api_client.dart';
import 'package:flutter_application_1/data/open_dog_registry_client.dart';
import 'package:flutter_application_1/diagnosis/care_profile.dart';
import 'package:flutter_application_1/ui/linked_data_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object> _dog(String name) => {
  'name': name,
  'image_link': '',
  'energy': 2,
  'barking': 1,
  'shedding': 3,
  'grooming': 1,
  'trainability': 3,
};

void main() {
  testWidgets('자동 추천에 브로홀머와 나폴리탄 마스티프가 없다', (tester) async {
    final api = DogsApiClient(
      apiKey: 'test',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode([
            _dog('Broholmer'),
            _dog('Neapolitan Mastiff'),
            _dog('Maltese'),
          ]),
          200,
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              LinkedDataPanel(
                profile: const CareProfile(
                  housingType: HousingType.apartment,
                  petPolicy: PetPolicy.unknown,
                  walkAccess: true,
                  noiseSensitive: false,
                  absenceHours: 8,
                  careMinutes: 45,
                  outingDaysPerWeek: 3,
                  monthlyBudgetKrw: 80000,
                  canCoverInitialCost: false,
                  emergencyFund: EmergencyFund.partial,
                  incomeShockCapacity: IncomeShockCapacity.partial,
                  hasLongTermPlan: false,
                  hasCareContinuity: false,
                  allergy: AllergyLevel.none,
                ),
                dogsApi: api,
                registry: OpenDogRegistryClient(
                  client: MockClient(
                    (_) async => http.Response(
                      jsonEncode({'status': 'success', 'data': []}),
                      200,
                    ),
                  ),
                ),
                abandonmentApi: AbandonmentApiClient(serviceKey: ''),
                openUrl: (_) async => false,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Maltese'), findsWidgets);
    expect(find.textContaining('Broholmer'), findsNothing);
    expect(find.textContaining('Neapolitan'), findsNothing);
    expect(find.textContaining('국내에서 흔히 키우는 견종만'), findsOneWidget);
    expect(find.byKey(const Key('nearbyRescuedDogsButton')), findsOneWidget);
    expect(find.byKey(const Key('breedLiveArButton')), findsNothing);
    expect(find.text('사진에 비춰 설명 듣기'), findsNothing);
  });
}
