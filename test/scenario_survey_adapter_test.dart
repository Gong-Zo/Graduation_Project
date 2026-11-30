import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/data/breed_match.dart';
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

  test('시나리오 선택이 갈리면 견종 활동량도 갈린다', () {
    Map<String, int> answers(int choice) => {
      for (final section in scenarioSections)
        for (final question in section.questions) question.id: choice,
    };

    final proactiveResponse = legacyResponseFromScenarios(answers(0));
    final waitResponse = legacyResponseFromScenarios(answers(2));
    final proactive = BreedPreference.fromCheck(
      profile: proactiveResponse.toCareProfile(),
      score: SurveyScorer.score(proactiveResponse),
    );
    final wait = BreedPreference.fromCheck(
      profile: waitResponse.toCareProfile(),
      score: SurveyScorer.score(waitResponse),
    );

    expect(proactive.energy, greaterThan(wait.energy));
  });
}
