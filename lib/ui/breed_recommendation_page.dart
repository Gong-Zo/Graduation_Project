import 'package:flutter/material.dart';

import '../data/dogs_api_client.dart';
import '../diagnosis/care_profile.dart';
import 'linked_data_panel.dart';
import 'shared/home_action_button.dart';

class BreedRecommendationPage extends StatelessWidget {
  const BreedRecommendationPage({
    super.key,
    required this.profile,
    this.dogsApi,
  });

  final CareProfile profile;
  final DogsApiClient? dogsApi;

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
                  '${profile.absenceHours}-${profile.careMinutes}-${profile.outingDaysPerWeek}-${profile.monthlyBudgetKrw}-${profile.noiseSensitive}',
                ),
                profile: profile,
                dogsApi: dogsApi,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
