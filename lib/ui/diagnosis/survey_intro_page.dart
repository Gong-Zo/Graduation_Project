/// 자가점검 안내. 예전 60문항으로 점수를 보고, 그 점수로 견종을 추천한다.
import 'package:flutter/material.dart';

import '../shared/app_page_route.dart';
import '../shared/feature_screen.dart';
import '../survey_page.dart';

class SurveyIntroPage extends StatelessWidget {
  const SurveyIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FeatureScreen(
      title: '자가점검 안내',
      description: '반려견 맞이를 위한\n준비도 자가점검',
      icon: Icons.fact_check_outlined,
      children: [
        const FeatureInfoCard(
          title: '현재의 생활을 기준으로 답해 주세요',
          description:
              '생활·경제·돌봄 60문항을 차례로 살펴봅니다. 정답은 없으며, 답은 견종을 고르는 데만 쓰입니다.',
        ),
        const FeatureInfoCard(
          title: '점수를 보고 견종을 추천받아요',
          description:
              '생활·경제·돌봄 영역 점수를 보여 주고, 같은 점수로 국내에서 흔히 키우는 견종을 추천합니다. '
              '입양 허가·거부가 아닙니다.',
          icon: Icons.insights_outlined,
        ),
        const FeatureInfoCard(
          title: '자가진단과 다릅니다',
          description:
              '자가진단은 한 장면을 그려 보는 연습이고, 점수도 견종 추천도 하지 않습니다. '
              '점검은 예전 60문항 그대로입니다.',
          icon: Icons.theater_comedy_outlined,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => Navigator.of(
            context,
          ).push(appPageRoute<void>(builder: (_) => const SurveyPage())),
          icon: const Icon(Icons.arrow_forward),
          label: const Text('자가점검 시작하기'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: const Color(0xFF438FB8),
          ),
        ),
      ],
    );
  }
}
