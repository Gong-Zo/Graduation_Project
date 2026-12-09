/// 자가진단 장면 목록. 점수는 내지 않고 다음 장면으로만 이어 준다.
import '../survey/scenario_questions.dart';
import 'diagnosis_scenario.dart';

/// 빈 집 장면 다음에 슬현 시나리오 문항을 같은 형식으로 붙인다.
final List<DiagnosisScene> diagnosisScenes = [
  weekdayEmptyHomeScene,
  for (final section in scenarioSections)
    for (final question in section.questions)
      if (question.id != 'life_05') _fromQuestion(question, section.title),
];

DiagnosisScene _fromQuestion(ScenarioQuestion question, String section) {
  return DiagnosisScene(
    id: question.id,
    title: question.title,
    story: question.prompt,
    prompt: '이 장면에서 가장 가까운 쪽은 어느 쪽인가요?',
    section: section,
    choices: [
      for (var i = 0; i < question.options.length; i++)
        ScenarioChoice(
          id: '${question.id}_$i',
          label: question.options[i],
          reflection: _reflectionFor(i),
        ),
    ],
  );
}

String _reflectionFor(int index) {
  return switch (index) {
    0 =>
      '미리 준비하고 일상을 맞추는 쪽에 가깝습니다. '
          '이 선택은 참고일 뿐이고, 점수는 내지 않으며 입양 허가·거부가 아닙니다.',
    1 =>
      '도움을 받거나 조율하는 쪽에 가깝습니다. '
          '실제로 누구에게 부탁할 수 있는지만 한 번 더 그려 보면 좋습니다. '
          '점수는 내지 않으며 입양 허가·거부가 아닙니다.',
    _ =>
      '나중에 맞추거나 지켜보는 쪽에 가깝습니다. '
          '같은 상황이 반복되면 부담이 커질 수 있으니, 미리 대안을 생각해 두면 좋습니다. '
          '점수는 내지 않으며 입양 허가·거부가 아닙니다.',
  };
}
