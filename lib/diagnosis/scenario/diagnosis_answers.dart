/// 장면 선택을 60문항 엔진 입력으로 바꾼다. 화면에는 점수를 두지 않는다.
import '../survey/legacy_scenario_adapter.dart';
import '../survey/scenario_questions.dart';
import '../survey/survey_response.dart';
import 'diagnosis_scenario.dart';

/// 고르지 않은 문항은 가운데 선택(1)으로 채워 견종 추천이 비지 않게 한다.
Map<String, int> scenarioAnswerIndexes(Map<String, String> choiceByScene) {
  final answers = <String, int>{
    for (final section in scenarioSections)
      for (final question in section.questions) question.id: 1,
  };
  final home = choiceByScene[weekdayEmptyHomeScene.id];
  if (home != null) {
    answers['life_05'] = switch (home) {
      'almost_together' => 0,
      'few_hours' => 1,
      _ => 2,
    };
  }
  for (final entry in choiceByScene.entries) {
    final match = RegExp(r'^(.+)_([0-2])$').firstMatch(entry.value);
    if (match != null) {
      answers[match.group(1)!] = int.parse(match.group(2)!);
    }
  }
  return answers;
}

SurveyResponse surveyResponseFromDiagnosisChoices(
  Map<String, String> choiceByScene,
) {
  return legacyResponseFromScenarios(scenarioAnswerIndexes(choiceByScene));
}

/// 점수 없이 보여 줄 안내 문장.
String diagnosisFeedbackSummary({required bool needsCare, required bool warning}) {
  if (warning) {
    return '장면 선택으로 보면, 긴 부재나 돌봄 공백을 먼저 현실에서 그려 보는 편이 좋습니다. '
        '점수는 화면에 두지 않습니다. 입양 허가·거부가 아닙니다.';
  }
  if (needsCare) {
    return '장면 선택으로 보면, 몇 가지는 미리 손보면 더 편해질 수 있습니다. '
        '점수는 화면에 두지 않습니다. 입양 허가·거부가 아닙니다.';
  }
  return '장면 선택으로 보면, 생활·돌봄을 미리 맞추는 쪽에 가깝습니다. '
      '점수는 화면에 두지 않습니다. 입양 허가·거부가 아닙니다.';
}

/// 지켜보는 쪽에 가까운 선택의 안내만 모아 피드백 카드에 둔다.
List<String> diagnosisHighlightReflections({
  required List<DiagnosisScene> scenes,
  required Map<String, String> choiceByScene,
}) {
  final lines = <String>[];
  for (final scene in scenes) {
    final id = choiceByScene[scene.id];
    if (id == null) continue;
    final index = scene.choices.indexWhere((choice) => choice.id == id);
    if (index < 0 || index < scene.choices.length - 1) continue;
    lines.add('${scene.title}: ${scene.choices[index].reflection}');
  }
  if (lines.length <= 6) return lines;
  return lines.take(6).toList();
}
