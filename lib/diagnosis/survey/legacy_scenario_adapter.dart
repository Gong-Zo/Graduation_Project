/// 시나리오 선택(A/B/C)을 기존 60문항 SurveyResponse로 바꿔 점수를 낸다. 진단 화면은 이 파일을 쓰지 않는다.
import 'survey_response.dart';

/// 시나리오 채점이 따로 정해지기 전까지 기존 결과 화면을 유지한다.
SurveyResponse legacyResponseFromScenarios(Map<String, int> answers) {
  int answer(String id) {
    final value = answers[id];
    if (value == null || value < 0 || value > 2) {
      throw ArgumentError.value(value, 'answers[$id]', 'Expected A, B, or C');
    }
    return value;
  }

  T choice<T>(String id, List<T> values) => values[answer(id)];

  YesNo yesNo(String id) => answer(id) == 2 ? YesNo.no : YesNo.yes;

  YesNo yesNoIfAllProactive(Iterable<String> ids) =>
      ids.every((id) => answer(id) < 2) ? YesNo.yes : YesNo.no;

  final life05 = answer('life_05');
  final life09 = answer('life_09');
  final life10 = answer('life_10');

  return SurveyResponse(
    life: LifeAnswers(
      weekdayAlone: choice('life_05', const [
        WeekdayAlone.h3to4,
        WeekdayAlone.h4to5,
        WeekdayAlone.h5plus,
      ]),
      leaveHour: 8,
      leaveMinute: 0,
      // 선택마다 부재 시간이 갈리게 해서 견종 활동량이 같아지지 않게 한다.
      returnHour: switch (life05) {
        0 => 14,
        1 => 16,
        _ => 19,
      },
      returnMinute: 0,
      outingDays: choice('life_03', const [
        OutingDays.d0to1,
        OutingDays.d2to3,
        OutingDays.d4to5,
      ]),
      walkDays: choice('life_02', const [
        WalkDays.everyday,
        WalkDays.d5to6,
        WalkDays.d1to2,
      ]),
      dailyCare: choice('life_10', const [
        DailyCareTime.m120plus,
        DailyCareTime.m60to89,
        DailyCareTime.under30,
      ]),
      scheduledFeeding: choice('life_04', const [
        Ability.full,
        Ability.mostly,
        Ability.hard,
      ]),
      indoorPlay: choice('life_08', const [
        Ability.mostly,
        Ability.full,
        Ability.hard,
      ]),
      toiletPlan: choice('life_09', const [
        ToiletPlan.indoor,
        ToiletPlan.mixed,
        ToiletPlan.undecided,
      ]),
      cleanToilet: choice('life_09', const [
        Ability.full,
        Ability.mostly,
        Ability.hard,
      ]),
      afterWalkHygiene: choice('life_09', const [
        Ability.full,
        Ability.mostly,
        Ability.hard,
      ]),
      noiseBurden: choice('life_06', const [
        NoiseBurden.none,
        NoiseBurden.some,
        NoiseBurden.high,
      ]),
      walkEnvironment: choice('life_08', const [
        WalkEnvironment.enough,
        WalkEnvironment.some,
        WalkEnvironment.lacking,
      ]),
      housingType: choice('life_07', const [
        SurveyHousingType.house,
        SurveyHousingType.apartment,
        SurveyHousingType.other,
      ]),
      petAllowed: choice('life_07', const [
        PetAllowed.allowed,
        PetAllowed.allowed,
        PetAllowed.forbidden,
      ]),
      walkBarrier: choice('life_08', const [
        WalkBarrier.none,
        WalkBarrier.weather,
        WalkBarrier.noPlace,
      ]),
      dentalCare: choice('life_09', const [
        DentalCare.daily,
        DentalCare.weekly2to3,
        DentalCare.hard,
      ]),
      nightCare: choice('life_10', const [
        NightCare.always,
        NightCare.needsHelp,
        NightCare.hard,
      ]),
      weekdayWeekendGap: choice('life_04', const [
        WeekdayWeekendGap.same,
        WeekdayWeekendGap.little,
        WeekdayWeekendGap.much,
      ]),
      allergy: SurveyAllergy.unchecked,
      burdens: [
        if (life05 == 2) LifeBurden.longAbsence,
        if (answer('life_02') == 2) LifeBurden.dailyWalk,
        if (answer('life_06') == 2) LifeBurden.noise,
        if (life09 == 2) LifeBurden.hygiene,
        if (life10 == 2) LifeBurden.alone,
      ],
    ),
    economy: EconomyAnswers(
      canSustainBasicCost: yesNo('economy_05'),
      hasSeparateBudget: yesNo('economy_02'),
      monthlyBudget: choice('economy_02', const [
        MonthlyBudget.k10to135,
        MonthlyBudget.k7to10,
        MonthlyBudget.k3to5,
      ]),
      willTrackSpending: choice('economy_01', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      willPayOneYear: choice('economy_02', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      canCoverRoutineMedical: choice('economy_04', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      emergencyFund: choice('economy_03', const [
        EmergencyBand.k50plus,
        EmergencyBand.k30to50,
        EmergencyBand.under10,
      ]),
      plannedGroomingBudget: choice('economy_01', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      canCoverOverrun: choice('economy_03', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      canCoverSeniorCost: choice('economy_09', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      initialCost: choice('economy_01', const [
        InitialCost.full,
        InitialCost.partial,
        InitialCost.hard,
      ]),
      incomeShare: choice('economy_08', const [
        IncomeShare.under5,
        IncomeShare.p5to10,
        IncomeShare.p10plus,
      ]),
      incomeShock: choice('economy_05', const [
        IncomeShock.maintain,
        IncomeShock.partial,
        IncomeShock.hard,
      ]),
      petInsurance: choice('economy_09', const [
        PetInsurance.yesOrPlan,
        PetInsurance.yesOrPlan,
        PetInsurance.no,
      ]),
      canCoverWithLivingCost: choice('economy_10', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      boardingDayBudget: choice('economy_07', const [
        BoardingBudget.k6plus,
        BoardingBudget.k2to4,
        BoardingBudget.under2,
      ]),
      checkupPerYear: choice('economy_04', const [
        CheckupPerYear.threePlus,
        CheckupPerYear.one,
        CheckupPerYear.zero,
      ]),
      bigExpenseThisYear: choice('economy_10', const [
        YesNo.no,
        YesNo.no,
        YesNo.yes,
      ]),
      whoPays: choice('economy_07', const [
        WhoPays.self,
        WhoPays.family,
        WhoPays.self,
      ]),
      canCoverOngoingVet: choice('economy_06', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
    ),
    responsibility: ResponsibilityAnswers(
      primaryCarer: choice('life_01', const [
        PrimaryCarer.self,
        PrimaryCarer.service,
        PrimaryCarer.service,
      ]),
      hasWeekdayBackup: choice('life_01', const [
        YesNo.no,
        YesNo.yes,
        YesNo.no,
      ]),
      hasSickBackup: choice('life_10', const [YesNo.no, YesNo.yes, YesNo.no]),
      travelCare: choice('life_03', const [
        TravelCare.together,
        TravelCare.boarding,
        TravelCare.none,
      ]),
      travelDaysPerMonth: choice('life_03', const [
        TravelDays.d0to1,
        TravelDays.d2to3,
        TravelDays.d4to5,
      ]),
      checkedBoarding: choice('economy_07', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      tookPreEducation: choice('responsibility_01', const [
        YesNo.yes,
        YesNo.yes,
        YesNo.no,
      ]),
      appliedEducation: choice('responsibility_06', const [
        AppliedEducation.yes,
        AppliedEducation.yes,
        AppliedEducation.no,
      ]),
      hasTenYearPlan: yesNoIfAllProactive([
        'responsibility_09',
        'responsibility_10',
      ]),
      hasMoveJobPlan: yesNoIfAllProactive([
        'responsibility_08',
        'responsibility_10',
      ]),
      knowsEmergencyClinic: yesNo('responsibility_03'),
      knowsNightClinic: yesNo('responsibility_03'),
      knowsLegalDuty: yesNo('responsibility_10'),
      knowsBehaviorHelp: yesNoIfAllProactive([
        'responsibility_02',
        'responsibility_04',
        'responsibility_05',
        'responsibility_07',
      ]),
      knowsHealthResponse: yesNoIfAllProactive([
        'responsibility_03',
        'responsibility_06',
        'responsibility_09',
      ]),
      householdSize: HouseholdSize.one,
      hasNoSupportPlan: yesNoIfAllProactive([
        'responsibility_01',
        'responsibility_02',
        'responsibility_04',
        'responsibility_06',
        'responsibility_09',
      ]),
      assignedDailyWalker: yesNo('responsibility_07'),
      hasHouseholdConsent: choice('responsibility_08', const [
        HouseholdConsent.yes,
        HouseholdConsent.yes,
        HouseholdConsent.no,
      ]),
      willKeepDespiteProblems: yesNoIfAllProactive([
        'responsibility_05',
        'responsibility_10',
      ]),
    ),
  );
}
