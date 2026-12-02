/// 첫 실행 안내 슬라이드. 시작하기/건너뛰면 온보딩 완료로 저장한다.
import 'package:flutter/material.dart';

import '../../auth/auth_scope.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  // 슬현 온보딩 색. 진단은 점수 없는 장면, 점검은 60문항 점수와 견종 추천.
  static const _slides = [
    _OnboardingSlide(
      title: '하루 장면으로\n함께할 생활을 그려 봐요',
      description:
          '자가진단은 평일 저녁처럼 하루를 이야기로 보여 줍니다.\n고른 뒤에는 안내와 견종 추천이 이어지고, 점수는 화면에 두지 않습니다.',
      icon: Icons.theater_comedy_outlined,
      background: Color(0xFFE3F2F9),
      accent: Color(0xFF6A9BB8),
    ),
    _OnboardingSlide(
      title: '견종 추천이 필요할 때는\n자가점검을 해요',
      description:
          '60문항으로 생활·경제·돌봄 점수를 확인하고, 그 점수로 국내 동반견을 추천합니다.\n입양을 허가하거나 거부하지 않습니다.',
      icon: Icons.checklist_rounded,
      background: Color(0xFFEAF5FB),
      accent: Color(0xFF73A6C3),
    ),
    _OnboardingSlide(
      title: '맞춤 정보로\n더 든든하게!',
      description: '진단 결과에 맞는 교육 콘텐츠와\n입양 정보를 통해 더 현명한 반려 생활을 준비해요.',
      icon: Icons.home_rounded,
      background: Color(0xFFE3F1F8),
      accent: Color(0xFF5F9FC1),
    ),
  ];

  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_currentPage < _slides.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      return;
    }
    await AuthScope.of(context).completeOnboarding();
  }

  Future<void> _previous() {
    return _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFFCFEFF),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('onboardingSkipButton'),
                  onPressed: auth.busy ? null : auth.completeOnboarding,
                  child: const Text(
                    '건너뛰기',
                    style: TextStyle(color: Color(0xFF748A98)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) =>
                    _OnboardingSlideView(slide: _slides[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < _slides.length; index++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: index == _currentPage ? 10 : 9,
                          height: index == _currentPage ? 10 : 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index == _currentPage
                                ? const Color(0xFF4F8BB2)
                                : const Color(0xFFE4ECF2),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (_currentPage == 0)
                    _OnboardingButton(
                      key: const Key('onboardingNextButton'),
                      label: '다음',
                      onPressed: auth.busy ? null : _next,
                      primary: true,
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _OnboardingButton(
                            key: const Key('onboardingPreviousButton'),
                            label: '이전',
                            onPressed: auth.busy ? null : _previous,
                            primary: false,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OnboardingButton(
                            key: Key(
                              isLastPage
                                  ? 'onboardingStartButton'
                                  : 'onboardingNextButton',
                            ),
                            label: isLastPage ? '시작하기' : '다음',
                            onPressed: auth.busy ? null : _next,
                            primary: true,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.background,
    required this.accent,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color background;
  final Color accent;
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final illustrationHeight = constraints.maxHeight < 450 ? 170.0 : 230.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _OnboardingIllustration(
                  slide: slide,
                  height: illustrationHeight,
                ),
                const SizedBox(height: 20),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: const Color(0xFF283A48),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  slide.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    color: const Color(0xFF647785),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.slide, required this.height});

  final _OnboardingSlide slide;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: height * 0.88,
            height: height * 0.88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: slide.background,
            ),
          ),
          Container(
            width: height * 0.62,
            height: height * 0.62,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(slide.icon, size: height * 0.4, color: slide.accent),
          ),
          Positioned(
            top: height * 0.12,
            right: height * 0.15,
            child: Icon(
              Icons.favorite,
              size: height * 0.12,
              color: const Color(0xFF8ABBD4),
            ),
          ),
          Positioned(
            left: height * 0.12,
            bottom: height * 0.19,
            child: Icon(
              Icons.auto_awesome,
              size: height * 0.12,
              color: slide.accent.withValues(alpha: 0.65),
            ),
          ),
          Positioned(
            right: height * 0.13,
            bottom: height * 0.18,
            child: Icon(
              Icons.pets_outlined,
              size: height * 0.11,
              color: slide.accent.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingButton extends StatelessWidget {
  const _OnboardingButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: const Color(0xFF4F8BB2),
          shape: shape,
        ),
        child: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: const Color(0xFFF3F8FC),
        foregroundColor: const Color(0xFF647785),
        side: BorderSide.none,
        shape: shape,
      ),
      child: Text(label),
    );
  }
}
