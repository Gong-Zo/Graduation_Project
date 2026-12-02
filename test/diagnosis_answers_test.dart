/// 장면 선택이 엔진 입력과 점수 없는 안내 문장으로 바뀌는지.
import 'package:flutter_application_1/diagnosis/scenario/diagnosis_answers.dart';
import 'package:flutter_application_1/diagnosis/scenario/diagnosis_scenario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('빈 집 장면의 긴 부재는 life_05의 세 번째 선택으로 들어간다', () {
    final answers = scenarioAnswerIndexes({
      weekdayEmptyHomeScene.id: 'workday_long',
      'life_02': 'life_02_0',
    });
    expect(answers['life_05'], 2);
    expect(answers['life_02'], 0);
    expect(answers['economy_01'], 1);
  });

  test('피드백 문장에는 숫자 점수를 넣지 않는다', () {
    final summary = diagnosisFeedbackSummary(needsCare: true, warning: false);
    expect(summary, contains('점수는 화면에 두지 않습니다'));
    expect(summary, isNot(contains('종합')));
    expect(summary, isNot(contains(RegExp(r'[0-9]+점'))));
  });
}
