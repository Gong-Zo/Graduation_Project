/// 자가점검 점수와 생활 조건으로 견종 검색 조건을 만든다. 화면에는 점수를 쓰지 않는다.
import '../diagnosis/care_profile.dart';
import '../diagnosis/diagnosis_config.dart';
import '../diagnosis/survey/survey_scorer.dart';
import 'dog_breed.dart';

/// 자가점검 입력으로 정한 견종 조건. 종합 점수와는 별도다.
class BreedPreference {
  const BreedPreference({
    required this.energy,
    required this.maxBarking,
    required this.maxGrooming,
    required this.maxShedding,
    required this.summary,
  });

  final int energy;
  final int? maxBarking;
  final int? maxGrooming;
  final int? maxShedding;
  final String summary;

  /// 자가점검: 생활·경제 점수로 활동량·미용 한도를 정한다. 숫자는 요약에 넣지 않는다.
  factory BreedPreference.fromCheck({
    required CareProfile profile,
    required SurveyScore score,
  }) {
    final energy = energyForLifeScore(score.lifeScore);
    final lowTime = energy <= 2;
    final highTime = energy >= 4;
    final maxBarking = profile.noiseSensitive || score.lifeScore < 50
        ? 2
        : null;
    final maxGrooming = score.economyScore < 70 ? 2 : null;
    final maxShedding =
        profile.housingType == HousingType.studio ||
            profile.housingType == HousingType.officetel
        ? 2
        : null;
    final reasons = <String>[
      if (lowTime) '점검 결과, 활동량이 낮은 견종',
      if (highTime) '점검 결과, 활동량을 소화할 수 있는 견종',
      if (!lowTime && !highTime) '점검 결과에 맞춘 중간 활동량 견종',
      if (maxBarking != null) '짖음이 낮은 편인 견종',
      if (maxGrooming != null) '미용 부담이 작은 견종',
      if (maxShedding != null) '털 빠짐이 적은 견종',
    ];
    return BreedPreference(
      energy: energy,
      maxBarking: maxBarking,
      maxGrooming: maxGrooming,
      maxShedding: maxShedding,
      summary: '${reasons.join(', ')}을 앞에 둡니다.',
    );
  }

  factory BreedPreference.fromProfile(CareProfile profile) {
    final energy = energyForLifestyle(profile);
    final lowTime = energy <= 2;
    final highTime = energy >= 4;
    final maxBarking = profile.noiseSensitive ? 2 : null;
    final maxGrooming =
        profile.monthlyBudgetKrw < DiagnosisConfig.dogMonthlyMeanKrw ? 2 : null;
    final maxShedding =
        profile.housingType == HousingType.studio ||
            profile.housingType == HousingType.officetel
        ? 2
        : null;

    final reasons = <String>[
      if (lowTime) '집에 있는 시간이 짧아 활동량이 낮은 견종',
      if (highTime) '돌봄 시간을 확보할 수 있어 활동량이 있는 견종',
      if (!lowTime && !highTime) '생활 시간에 맞춘 중간 활동량 견종',
      if (profile.noiseSensitive) '소음에 취약해 짖음이 낮은 견종',
      if (maxGrooming != null) '월 예산이 평균보다 낮아 미용 부담이 작은 견종',
      if (maxShedding != null) '좁은 주거라 털 빠짐이 적은 견종',
    ];

    return BreedPreference(
      energy: energy,
      maxBarking: maxBarking,
      maxGrooming: maxGrooming,
      maxShedding: maxShedding,
      summary: '${reasons.join(', ')}을 앞에 둡니다.',
    );
  }
}

/// 자가점검 생활 점수를 활동량 1~5로 바꾼다. 화면에 이 숫자는 보이지 않는다.
int energyForLifeScore(int lifeScore) {
  if (lifeScore < 45) return 1;
  if (lifeScore < 58) return 2;
  if (lifeScore < 72) return 3;
  if (lifeScore < 85) return 4;
  return 5;
}

/// 부재·돌봄 시간으로 활동량 1~5를 정한다. 7일 기록 등 점검 점수가 없을 때 쓴다.
int energyForLifestyle(CareProfile profile) {
  final absence = profile.absenceHours;
  final care = profile.careMinutes;
  if (absence >= DiagnosisConfig.absenceWarningHours ||
      care < DiagnosisConfig.careLowMinutes) {
    return 1;
  }
  if (absence >= DiagnosisConfig.absenceMidHours ||
      care < DiagnosisConfig.careMidMinutes) {
    return 2;
  }
  if (absence <= DiagnosisConfig.absenceHighHours &&
      care >= DiagnosisConfig.careHighMinutes) {
    return 4;
  }
  if (absence <= DiagnosisConfig.absenceFullHours &&
      care >= DiagnosisConfig.careFullMinutes &&
      profile.outingDaysPerWeek <= DiagnosisConfig.outingFullDays) {
    return 5;
  }
  return 3;
}

/// 원하는 활동량부터 찾고, 없으면 가까운 값을 이 순서로 시도한다.
List<int> energyQueryOrder(int energy) {
  return switch (energy) {
    1 => const [1, 2],
    2 => const [2, 1, 3],
    4 => const [4, 3, 5],
    5 => const [5, 4],
    _ => const [3, 2, 4],
  };
}

/// 활동량이 같으면 가산, 짖음·미용·털빠짐 한도를 넘으면 감점한다.
int breedMatchScore(DogBreed breed, BreedPreference preference) {
  var score = breed.energy == preference.energy ? 3 : 0;
  score += _limitScore(breed.barking, preference.maxBarking, 2);
  score += _limitScore(breed.grooming, preference.maxGrooming, 1);
  score += _limitScore(breed.shedding, preference.maxShedding, 1);
  return score;
}

int _limitScore(int value, int? max, int weight) {
  if (max == null) return 0;
  return value <= max ? weight : -weight;
}

/// 맞는 정도 순으로 최대 5마리를 고른다.
List<DogBreed> rankBreeds(List<DogBreed> breeds, BreedPreference preference) {
  final ranked = [...breeds];
  ranked.sort((a, b) {
    final byScore = breedMatchScore(
      b,
      preference,
    ).compareTo(breedMatchScore(a, preference));
    if (byScore != 0) return byScore;
    return a.name.compareTo(b.name);
  });
  return ranked.take(5).toList();
}

/// 한 특성이 생활 기준에 맞는지 한국어 한 줄.
class BreedFitLine {
  const BreedFitLine({
    required this.fits,
    required this.text,
  });

  final bool fits;
  final String text;
}

/// 자가점검 평가 기준과 견종 특성을 항목별로 비교한다.
List<BreedFitLine> breedFitLines(DogBreed breed, BreedPreference preference) {
  final energyFits = breed.energy == preference.energy;
  final lines = <BreedFitLine>[
    BreedFitLine(
      fits: energyFits,
      text: energyFits
          ? '활동량: 맞음 · 생활 기준 ${preference.energy}, 이 견종 ${breed.energy}'
          : '활동량: 안 맞을 수 있음 · 생활 기준 ${preference.energy}인데 이 견종은 ${breed.energy}',
    ),
  ];
  final maxBarking = preference.maxBarking;
  if (maxBarking != null) {
    final fits = breed.barking <= maxBarking;
    lines.add(
      BreedFitLine(
        fits: fits,
        text: fits
            ? '짖음: 맞음 · 기준 $maxBarking 이하, 이 견종 ${breed.barking}'
            : '짖음: 안 맞을 수 있음 · 소음에 부담이 있어 $maxBarking 이하가 좋은데 이 견종은 ${breed.barking}',
      ),
    );
  }
  final maxGrooming = preference.maxGrooming;
  if (maxGrooming != null) {
    final fits = breed.grooming <= maxGrooming;
    lines.add(
      BreedFitLine(
        fits: fits,
        text: fits
            ? '미용: 맞음 · 기준 $maxGrooming 이하, 이 견종 ${breed.grooming}'
            : '미용: 안 맞을 수 있음 · 예산 대비 미용 부담이 큼. 기준 $maxGrooming 이하, 이 견종 ${breed.grooming}',
      ),
    );
  }
  return lines;
}

List<String> breedMatchNotes(DogBreed breed, BreedPreference preference) {
  return [for (final line in breedFitLines(breed, preference)) line.text];
}
