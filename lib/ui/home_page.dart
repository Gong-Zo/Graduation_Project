import 'package:flutter/material.dart';

import '../auth/auth_models.dart';
import '../auth/auth_scope.dart';
import 'adoption_list_page.dart';
import 'adoption/adoption_info_page.dart';
import 'diagnosis/diagnosis_intro_page.dart';
import 'diagnosis/survey_intro_page.dart';
import 'diagnosis_page.dart';
import 'mypage/mypage.dart';
import 'preparation/preparation_page.dart';
import 'shared/app_page_route.dart';

/// 슬현 홈 UI. 자가진단은 장면 피드백·견종 추천(점수 숨김), 점검은 60문항 점수.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// 회원만 열고, 비회원이면 로그인 안내 후 로그아웃으로 로그인 화면으로 보낸다.
  Future<void> _openMemberFeature(
    BuildContext context, {
    required AppFeature feature,
    required Widget page,
  }) async {
    final auth = AuthScope.of(context);
    if (auth.canAccess(feature)) {
      await Navigator.of(
        context,
      ).push(appPageRoute<void>(builder: (_) => page));
      return;
    }
    if (!context.mounted) return;
    final goLogin = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('로그인이 필요합니다'),
          content: const Text('이 기능은 회원만 사용할 수 있습니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('닫기'),
            ),
            FilledButton(
              key: const Key('guestLoginPromptButton'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('로그인'),
            ),
          ],
        );
      },
    );
    if (goLogin == true && context.mounted) {
      await AuthScope.of(context).logout();
    }
  }

  /// 하단 탭. 7일·마이페이지는 회원만, 보호동물·입양 정보는 비회원도 연다.
  Future<void> _openTab(BuildContext context, int index) async {
    switch (index) {
      case 0:
        return;
      case 1:
        await Navigator.of(
          context,
        ).push(appPageRoute<void>(builder: (_) => const AdoptionListPage()));
      case 2:
        await _openMemberFeature(
          context,
          feature: AppFeature.sevenDayTrial,
          page: const DiagnosisPage(initialSection: 1),
        );
      case 3:
        await Navigator.of(
          context,
        ).push(appPageRoute<void>(builder: (_) => const AdoptionInfoPage()));
      case 4:
        await _openMemberFeature(
          context,
          feature: AppFeature.myPage,
          page: const MyPage(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = AuthScope.of(context);
    final session = auth.session!;
    final label = session.isGuest ? '비회원' : session.user!.email;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFE7F3FA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.pets_rounded,
                size: 19,
                color: Color(0xFF488FB9),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              '펫비포',
              style: TextStyle(
                color: Color(0xFF263B4D),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('logoutButton'),
            tooltip: '로그아웃',
            onPressed: auth.busy ? null : auth.logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '안녕하세요!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF263B4D),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '반려견과 함께할 미래를 준비해요.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF657D8E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE0EBF2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 7,
                            color: Color(0xFF5B9EC5),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 132),
                            child: Text(
                              label,
                              key: const Key('sessionLabel'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: const Color(0xFF5C7385),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _TodayHero(
                  onTap: () => _openMemberFeature(
                    context,
                    feature: AppFeature.selfCheck,
                    page: const DiagnosisIntroPage(),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        '나에게 필요한 준비',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF263B4D),
                        ),
                      ),
                    ),
                    Text(
                      '진단은 장면 피드백·견종, 점검은 점수',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF71899A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.94,
                  children: [
                    _DashboardTile(
                      key: const Key('selfCheckTile'),
                      icon: Icons.theater_comedy_outlined,
                      title: '자가진단',
                      description: '하루 장면으로 생활을 그려 봐요.',
                      background: const Color(0xFFE7F4FA),
                      iconColor: const Color(0xFF4B94BE),
                      onTap: () => _openMemberFeature(
                        context,
                        feature: AppFeature.selfCheck,
                        page: const DiagnosisIntroPage(),
                      ),
                    ),
                    _DashboardTile(
                      key: const Key('selfSurveyTile'),
                      icon: Icons.fact_check_outlined,
                      title: '자가점검',
                      description: '60문항 점수로 견종을 추천받아요.',
                      background: const Color(0xFFE8EFFB),
                      iconColor: const Color(0xFF678BC5),
                      onTap: () => _openMemberFeature(
                        context,
                        feature: AppFeature.selfCheck,
                        page: const SurveyIntroPage(),
                      ),
                    ),
                    _DashboardTile(
                      key: const Key('sevenDayTile'),
                      icon: Icons.calendar_month_outlined,
                      title: '7일 생활 점검',
                      description: '실제 생활을 기록해 비교해요.',
                      background: const Color(0xFFE8EFFB),
                      iconColor: const Color(0xFF678BC5),
                      onTap: () => _openMemberFeature(
                        context,
                        feature: AppFeature.sevenDayTrial,
                        page: const DiagnosisPage(initialSection: 1),
                      ),
                    ),
                    _DashboardTile(
                      key: const Key('preparationTile'),
                      icon: Icons.menu_book_outlined,
                      title: '맞춤형 준비 지원',
                      description: '필요한 교육과 정보를 확인해요.',
                      background: const Color(0xFFEEF1FB),
                      iconColor: const Color(0xFF728BC3),
                      onTap: () => _openMemberFeature(
                        context,
                        feature: AppFeature.personalizedSupport,
                        page: const PreparationPage(),
                      ),
                    ),
                    _DashboardTile(
                      key: const Key('adoptionTile'),
                      icon: Icons.location_on_outlined,
                      title: '입양 관련 정보',
                      description: '보호소와 입양 절차를 알아봐요.',
                      background: const Color(0xFFEAF5FB),
                      iconColor: const Color(0xFF4C8EB7),
                      onTap: () => Navigator.of(context).push(
                        appPageRoute<void>(
                          builder: (_) => const AdoptionInfoPage(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF7FC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCEAF3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDFF0F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 20,
                          color: Color(0xFF4F84A7),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '오늘의 준비 TIP',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: const Color(0xFF477D9A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '함께 사는 가족과 먼저 이야기 나누면 준비가 더 든든해져요.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.45,
                                color: const Color(0xFF627B8B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE7F3FA),
        onDestinationSelected: (index) => _openTab(context, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            label: '보호동물 만나기',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: '7일 점검',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: '정보',
          ),
          NavigationDestination(icon: Icon(Icons.person_outline), label: '마이'),
        ],
      ),
    );
  }
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBFE8F5), Color(0xFFC9D8F4)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B83A3).withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -38,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.30),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: -48,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.48),
                  width: 16,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.60),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '오늘 시작할 수 있어요',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF3F718C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      Text(
                        '하루 장면으로\n생활을 그려 보기',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF244B65),
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '점수는 내지 않는 자가진단',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF4C6F82),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4C91BB),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '자가진단 시작',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            SizedBox(width: 5),
                            Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 78,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.52),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.68),
                          ),
                        ),
                        child: const Icon(
                          Icons.pets_rounded,
                          size: 42,
                          color: Color(0xFF4F87AC),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 0,
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 19,
                          color: const Color(0xFF537FA8).withValues(alpha: 0.9),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        left: 0,
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: const Color(
                            0xFF638DB7,
                          ).withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 홈 2x2 타일. 탭하면 회원 권한 검사를 거친다.
class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.background,
    required this.onTap,
    this.iconColor = const Color(0xFF488FB9),
  });

  final IconData icon;
  final String title;
  final String description;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE0EBF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: background,
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF8AA0AF),
                    size: 20,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF263B4D),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.35,
                  color: const Color(0xFF657D8E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
