import 'package:flutter/material.dart';

import '../data/dogs_api_client.dart';
import '../diagnosis/care_profile.dart';
import '../diagnosis/guide/readiness_guide.dart';
import '../diagnosis/readiness_result.dart';
import '../diagnosis/survey/survey_scorer.dart';
import 'breed_recommendation_page.dart';
import 'diagnosis/diagnosis_detail_page.dart';
import 'shared/app_page_route.dart';
import 'shared/home_action_button.dart';

class SurveyResultPage extends StatelessWidget {
  const SurveyResultPage({
    super.key,
    required this.score,
    required this.profile,
    this.guideFuture,
    this.historySaveFuture,
    this.guest = false,
    this.dogsApi,
  });

  final SurveyScore score;
  final CareProfile profile;
  final Future<ReadinessGuide>? guideFuture;
  final Future<bool>? historySaveFuture;
  final bool guest;
  final DogsApiClient? dogsApi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('준비도 결과'),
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
              Text(
                '자가점검 결과를 확인해 보세요',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF263B4D),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '지금의 준비 상태를 돌아보고, 조금 더 살펴보면 좋을 점을 안내합니다.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF5F7787),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  '시나리오 답변은 현재 기존 평가 기준에 임시 반영됩니다. 시나리오에 맞춘 평가 기준은 추후 조정될 예정입니다.',
                  style: TextStyle(height: 1.4, color: Color(0xFF49697D)),
                ),
              ),
              const SizedBox(height: 16),
              FutureBuilder<ReadinessGuide>(
                future: guideFuture,
                builder: (context, snapshot) => Column(
                  children: [
                    _ResultCard(
                      score: score,
                      profile: profile,
                      guide: snapshot.data,
                      dogsApi: dogsApi,
                    ),
                    if (guideFuture != null) ...[
                      const SizedBox(height: 12),
                      _GuideStatus(snapshot: snapshot),
                    ],
                  ],
                ),
              ),
              if (guest || historySaveFuture != null) ...[
                const SizedBox(height: 12),
                _HistoryStatus(future: historySaveFuture, guest: guest),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.score,
    required this.profile,
    required this.guide,
    required this.dogsApi,
  });

  final SurveyScore score;
  final CareProfile profile;
  final ReadinessGuide? guide;
  final DogsApiClient? dogsApi;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final label = switch (score.label) {
      ReadinessLabel.ready => '준비완료',
      ReadinessLabel.needsWork => '보완필요',
      ReadinessLabel.warning => '경고',
    };
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFE3ECF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.78, end: 1),
                duration: const Duration(milliseconds: 720),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEAF5FB),
                    border: Border.all(color: primary, width: 5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${score.totalScore}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF263B4D),
                            ),
                      ),
                      const Text('종합 점수'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                '종합 ${score.totalScore}점 · $label',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            _scoreBar(context, '생활', score.lifeScore),
            _scoreBar(context, '경제', score.economyScore),
            _scoreBar(context, '책임', score.responsibilityScore),
            if (score.warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final warning in score.warnings)
                _ResultMessage(
                  icon: Icons.warning_amber_rounded,
                  text: warning.message,
                  color: const Color(0xFFB96835),
                ),
            ],
            if (score.habits.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '조금 더 살펴보면 좋을 점',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              for (final habit in score.habits)
                _ResultMessage(
                  icon: Icons.lightbulb_outline_rounded,
                  text: habit,
                  color: primary,
                ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                '이 안내는 입양 허가나 거부가 아닙니다.',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                appPageRoute<void>(
                  builder: (_) =>
                      DiagnosisDetailPage(score: score, guide: guide),
                ),
              ),
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('상세 결과 보기'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: primary,
                side: BorderSide(color: primary),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                appPageRoute<void>(
                  builder: (_) => BreedRecommendationPage(
                    profile: profile,
                    dogsApi: dogsApi,
                  ),
                ),
              ),
              icon: const Icon(Icons.pets),
              label: const Text('생활에 맞는 견종 찾아보기'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: primary,
                side: BorderSide(color: primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreBar(BuildContext context, String label, int value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 10,
                color: const Color(0xFF5A9ABF),
                backgroundColor: const Color(0xFFE5EFF4),
              ),
            ),
          ),
          SizedBox(width: 42, child: Text('$value점', textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

class _GuideStatus extends StatelessWidget {
  const _GuideStatus({required this.snapshot});

  final AsyncSnapshot<ReadinessGuide> snapshot;

  @override
  Widget build(BuildContext context) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const _StatusCard(
        icon: Icons.auto_awesome_outlined,
        message: '결과 안내를 준비하고 있어요.',
      );
    }
    if (snapshot.hasError) {
      return _StatusCard(
        icon: Icons.info_outline,
        message: '결과 안내를 불러오지 못했습니다: ${snapshot.error}',
      );
    }
    final guide = snapshot.data;
    if (guide == null) return const SizedBox.shrink();
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE3ECF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              guide.fromModel ? 'Gemini 안내' : '엔진 안내',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(guide.summary),
            for (final action in guide.actions) ...[
              const SizedBox(height: 8),
              _ResultMessage(
                icon: Icons.check_circle_outline,
                text: action.text,
                color: const Color(0xFF5A9ABF),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '${guide.housingNote}\n${guide.boundary}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: const Color(0xFF5F7787)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryStatus extends StatelessWidget {
  const _HistoryStatus({required this.future, required this.guest});

  final Future<bool>? future;
  final bool guest;

  @override
  Widget build(BuildContext context) {
    if (guest || future == null) {
      return const _StatusCard(
        icon: Icons.bookmark_border,
        message: '비회원 결과는 진단 기록에 저장되지 않습니다.',
      );
    }
    return FutureBuilder<bool>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _StatusCard(
            icon: Icons.bookmark_border,
            message: '자가점검 결과를 저장하고 있어요.',
          );
        }
        if (snapshot.hasError) {
          return _StatusCard(
            icon: Icons.error_outline,
            message: '자가점검 기록 저장에 실패했습니다: ${snapshot.error}',
          );
        }
        return const _StatusCard(
          icon: Icons.bookmark_added_outlined,
          message: '자가점검 결과를 마이페이지 기록에 저장했습니다.',
        );
      },
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFEAF5FB),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF438FB8)),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _ResultMessage extends StatelessWidget {
  const _ResultMessage({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
