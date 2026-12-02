/// 자가진단 결과. 점수는 숨기고 안내 문장과 견종 추천만 보여 준다.
import 'package:flutter/material.dart';

import '../../data/abandonment_api_client.dart';
import '../../data/dogs_api_client.dart';
import '../../data/open_dog_registry_client.dart';
import '../../diagnosis/guide/readiness_guide.dart';
import '../../diagnosis/guide/readiness_guide_service.dart';
import '../../diagnosis/readiness_result.dart';
import '../../diagnosis/scenario/diagnosis_answers.dart';
import '../../diagnosis/scenario/diagnosis_scenario.dart';
import '../../diagnosis/survey/survey_engine.dart';
import '../../diagnosis/survey/survey_scorer.dart';
import '../breed_recommendation_page.dart';
import '../shared/app_page_route.dart';
import '../shared/home_action_button.dart';

class DiagnosisFeedbackPage extends StatelessWidget {
  const DiagnosisFeedbackPage({
    super.key,
    required this.choiceByScene,
    required this.scenes,
    this.guideService,
    this.dogsApi,
    this.registry,
    this.abandonmentApi,
  });

  final Map<String, String> choiceByScene;
  final List<DiagnosisScene> scenes;
  final ReadinessGuideService? guideService;
  final DogsApiClient? dogsApi;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  @override
  Widget build(BuildContext context) {
    final response = surveyResponseFromDiagnosisChoices(choiceByScene);
    final score = const SurveyEngine().evaluate(response);
    final profile = response.toCareProfile();
    final highlights = diagnosisHighlightReflections(
      scenes: scenes,
      choiceByScene: choiceByScene,
    );
    final summary = diagnosisFeedbackSummary(
      needsCare: score.label == ReadinessLabel.needsWork,
      warning: score.label == ReadinessLabel.warning,
    );
    final guideFuture = (guideService ?? ReadinessGuideService()).explain(
      score.toReadinessResult(profile),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('진단 피드백'),
        backgroundColor: const Color(0xFFF3F8FC),
        actions: const [HomeActionButton()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                '장면을 모두 그려 봤어요',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF263B4D),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary,
                style: const TextStyle(height: 1.5, color: Color(0xFF5F7787)),
              ),
              const SizedBox(height: 16),
              _FeedbackCard(
                title: '이 진단에서 생각해 볼 점',
                lines: [
                  for (final warning in score.warnings) warning.message,
                  ...score.habits,
                  ...highlights,
                ],
              ),
              FutureBuilder<ReadinessGuide>(
                future: guideFuture,
                builder: (context, snapshot) {
                  final guide = snapshot.data;
                  if (guide == null) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(),
                      );
                    }
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _FeedbackCard(
                      title: '미리 손보면 좋은 점',
                      lines: [for (final action in guide.actions) action.text],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('diagnosisBreedButton'),
                onPressed: () => Navigator.of(context).push(
                  appPageRoute<void>(
                    builder: (_) => BreedRecommendationPage(
                      profile: profile,
                      score: score,
                      dogsApi: dogsApi,
                      registry: registry,
                      abandonmentApi: abandonmentApi,
                    ),
                  ),
                ),
                icon: const Icon(Icons.pets),
                label: const Text('생활에 맞는 견종 찾아보기'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF438FB8),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '견종은 장면 선택으로 고른 생활 조건으로 추천합니다. 점수는 화면에 두지 않습니다.',
                style: TextStyle(color: Color(0xFF5F7787), height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE0EBF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF438FB8),
              ),
            ),
            const SizedBox(height: 8),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: Color(0xFF438FB8),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(line, style: const TextStyle(height: 1.45))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
