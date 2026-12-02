/// 견종 추천 사진을 AR 마커로 쓰는 페이로드·소개·화면 진입.
import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/breed_ar_hash.dart';
import 'package:flutter_application_1/data/breed_ar_target.dart';
import 'package:flutter_application_1/data/breed_match.dart';
import 'package:flutter_application_1/data/dog_breed.dart';
import 'package:flutter_application_1/diagnosis/care_profile.dart';
import 'package:flutter_application_1/ui/ar/breed_live_ar_page.dart';
import 'package:flutter_application_1/ui/ar/breed_photo_ar_page.dart';
import 'package:flutter_test/flutter_test.dart';

const _maltese = DogBreed(
  name: 'Maltese',
  imageLink: 'https://example.com/maltese.jpg',
  energy: 2,
  barking: 2,
  shedding: 1,
  grooming: 3,
  trainability: 4,
);

void main() {
  test('사진 지문으로 견종을 가린다', () {
    final lightThenDark = List<int>.generate(72, (i) => i % 9 < 4 ? 40 : 200);
    final similar = List<int>.generate(72, (i) => i % 9 < 4 ? 50 : 180);
    final other = List<int>.generate(72, (i) => i % 9 < 4 ? 200 : 40);
    final a = breedArDHashFromGray(lightThenDark);
    final b = breedArDHashFromGray(similar);
    final c = breedArDHashFromGray(other);
    expect(breedArHamming(a, b), lessThan(8));
    expect(
      matchBreedArFingerprint(a, [
        BreedArFingerprint(id: 'Maltese', bits: b),
        BreedArFingerprint(id: 'Poodle', bits: c),
      ]),
      'Maltese',
    );
  });

  test('QR 페이로드에서 견종 이름을 읽는다', () {
    expect(breedArQrPayload('Maltese'), 'PB1:Maltese');
    expect(parseBreedArQrPayload('PB1:Maltese'), 'Maltese');
    expect(parseBreedArQrPayload('https://x'), isNull);
    expect(breedSpokenName('Maltese'), '말티즈');
  });

  test('사진 있는 추천 견종만 타깃이 되고 소개에 점수를 넣지 않는다', () {
    const empty = DogBreed(
      name: 'Poodle',
      imageLink: '',
      energy: 2,
      barking: 1,
      shedding: 1,
      grooming: 2,
      trainability: 4,
    );
    final targets = breedArTargetsFrom(
      breeds: const [_maltese, empty],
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
    );
    expect(targets, hasLength(1));
    expect(targets.single.englishName, 'Maltese');
    expect(targets.single.introText, contains('말티즈'));
    expect(targets.single.introText, isNot(contains('생활 기준')));
    expect(targets.single.qrPayload, 'PB1:Maltese');
  });

  test('카메라로 만나기는 사진이 없어도 타깃을 만든다', () {
    const empty = DogBreed(
      name: 'Maltese',
      imageLink: '',
      energy: 2,
      barking: 2,
      shedding: 1,
      grooming: 3,
      trainability: 4,
    );
    final targets = breedArTargetsFrom(
      breeds: const [empty],
      requirePhoto: false,
    );
    expect(targets, hasLength(1));
    expect(targets.single.earStyle, isNotEmpty);
    expect(targets.single.coatHex, startsWith('#'));
  });

  testWidgets('AR 화면에서 사진을 눌러 소개를 미리 본다', (tester) async {
    final targets = breedArTargetsFrom(breeds: const [_maltese]);
    await tester.pumpWidget(
      MaterialApp(home: BreedPhotoArPage(targets: targets)),
    );
    expect(find.text('사진에 비춰 설명 듣기'), findsOneWidget);
    await tester.tap(find.byKey(const Key('arPreview-Maltese')));
    await tester.pump();
    expect(find.textContaining('안녕, 나는 말티즈야'), findsOneWidget);
    await tester.tap(find.byKey(const Key('openLiveArFromPhoto')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('카메라로 만나기'), findsWidgets);
  });

  testWidgets('카메라로 만나기 화면에서 견종을 고른다', (tester) async {
    final targets = breedArTargetsFrom(
      breeds: const [_maltese],
      requirePhoto: false,
    );
    await tester.pumpWidget(
      MaterialApp(home: BreedLiveArPage(targets: targets)),
    );
    expect(find.text('카메라로 만나기'), findsOneWidget);
    expect(find.byKey(const Key('liveBreed-Maltese')), findsOneWidget);
    expect(find.textContaining('안녕, 나는 말티즈야'), findsOneWidget);
  });
}
