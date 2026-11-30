import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/diagnosis/survey/legacy_scenario_adapter.dart';
import 'package:flutter_application_1/diagnosis/survey/scenario_questions.dart';
import 'package:flutter_application_1/diagnosis/survey/survey_scorer.dart';

void main() {
  test('scenario choices feed the existing scoring flow', () {
    final allProactive = {
      for (final section in scenarioSections)
        for (final question in section.questions) question.id: 0,
    };
    final allWait = {
      for (final section in scenarioSections)
        for (final question in section.questions) question.id: 2,
    };

    final proactiveScore = SurveyScorer.score(
      legacyResponseFromScenarios(allProactive),
    );
    final waitScore = SurveyScorer.score(legacyResponseFromScenarios(allWait));

    expect(proactiveScore.totalScore, greaterThan(waitScore.totalScore));
  });

  test('legacy mapping requires a choice for every scenario', () {
    expect(() => legacyResponseFromScenarios({}), throwsArgumentError);
  });
}
