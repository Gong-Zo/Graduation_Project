/// 점검 결과에서 연 견종 추천 화면. 입양 허가·거부를 말하지 않는다.
import 'package:flutter/material.dart';

import '../data/abandonment_api_client.dart';
import '../data/dogs_api_client.dart';
import '../data/open_dog_registry_client.dart';
import '../diagnosis/care_profile.dart';
import '../diagnosis/survey/survey_scorer.dart';
import 'linked_data_panel.dart';
import 'shared/home_action_button.dart';

class BreedRecommendationPage extends StatelessWidget {
  const BreedRecommendationPage({
    super.key,
    required this.profile,
    this.score,
    this.dogsApi,
    this.registry,
    this.abandonmentApi,
  });

  final CareProfile profile;
  final SurveyScore? score;
  final DogsApiClient? dogsApi;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('견종 추천'),
        backgroundColor: const Color(0xFFF3F8FC),
        actions: const [HomeActionButton()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              LinkedDataPanel(
                key: ValueKey(
                  '${score?.lifeScore}-${score?.economyScore}-${profile.absenceHours}-${profile.careMinutes}',
                ),
                profile: profile,
                score: score,
                dogsApi: dogsApi,
                registry: registry,
                abandonmentApi: abandonmentApi,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
