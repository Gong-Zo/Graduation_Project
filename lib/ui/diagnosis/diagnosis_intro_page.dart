/// 자가진단 시작 안내. 점수를 내지 않고 점검·견종 추천과 섞지 않는다.
import 'package:flutter/material.dart';

import '../shared/app_page_route.dart';
import '../shared/feature_screen.dart';
import 'scenario_diagnosis_page.dart';

/// 홈 자가진단 입구. 장면 선택만 이어진다.
class DiagnosisIntroPage extends StatelessWidget {
  const DiagnosisIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FeatureScreen(
      title: '자가진단 안내',
      description: '반려견 맞이를 위한\n생활 시나리오 자가진단',
      icon: Icons.theater_comedy_outlined,
      children: [
        const FeatureInfoCard(
          title: '장면 속으로 들어가 고릅니다',
          description:
              '문항처럼 “몇 시간인가요?”만 묻지 않고, 평일 저녁 같은 하루를 이야기로 보여 줍니다. '
              '고른 뒤에 준비해 볼 점만 안내하며, 점수는 매기지 않습니다.',
        ),
        const FeatureInfoCard(
          title: '입양 허가·거부가 아닙니다',
          description:
              '시나리오 선택은 생활을 그려 보는 연습입니다. 입양을 허가하거나 거부하지 않습니다.',
          icon: Icons.front_hand_outlined,
        ),
        const FeatureInfoCard(
          title: '견종 추천은 자가점검에서',
          description:
              '진단은 장면을 그려 보는 곳입니다. 점수와 견종 추천은 홈의 자가점검에서 확인할 수 있습니다.',
          icon: Icons.pets_outlined,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            appPageRoute<void>(
              builder: (_) => const ScenarioDiagnosisPage(),
            ),
          ),
          icon: const Icon(Icons.arrow_forward),
          label: const Text('자가진단 시작하기'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: const Color(0xFF438FB8),
          ),
        ),
      ],
    );
  }
}
