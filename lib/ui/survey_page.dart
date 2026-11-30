import 'package:flutter/material.dart';

import '../auth/auth_scope.dart';
import '../data/dogs_api_client.dart';
import '../diagnosis/guide/readiness_guide_service.dart';
import '../diagnosis/survey/legacy_scenario_adapter.dart';
import '../diagnosis/survey/scenario_questions.dart';
import '../diagnosis/survey/survey_engine.dart';
import '../diagnosis/survey/survey_history_store.dart';
import 'shared/app_page_route.dart';
import 'shared/home_action_button.dart';
import 'survey_result_page.dart';

/// 안내 → 생활·경제·돌봄 책임 시나리오 → 기존 결과 화면.
class SurveyPage extends StatefulWidget {
  const SurveyPage({
    super.key,
    this.historyStore,
    this.guideService,
    this.dogsApi,
  });

  final SurveyHistoryStore? historyStore;
  final ReadinessGuideService? guideService;
  final DogsApiClient? dogsApi;

  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> {
  static const _engine = SurveyEngine();
  static const _sectionAccents = <Color>[
    Color(0xFF4B94BE),
    Color(0xFF678BC5),
    Color(0xFF728BC3),
  ];
  static const _sectionTints = <Color>[
    Color(0xFFE7F4FA),
    Color(0xFFE8EFFB),
    Color(0xFFEEF1FB),
  ];
  static const _sectionIcons = <IconData>[
    Icons.home_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.favorite_border_rounded,
  ];
  static final _steps = <_QuestionStep>[
    for (
      var sectionIndex = 0;
      sectionIndex < scenarioSections.length;
      sectionIndex++
    )
      for (
        var questionIndex = 0;
        questionIndex < scenarioSections[sectionIndex].questions.length;
        questionIndex++
      )
        _QuestionStep(sectionIndex, questionIndex),
  ];

  final _surveyScrollController = ScrollController();
  final Map<String, int> _answers = {};

  bool _started = false;
  int _currentStep = 0;

  _QuestionStep get _step => _steps[_currentStep];
  ScenarioSection get _section => scenarioSections[_step.sectionIndex];
  ScenarioQuestion get _question => _section.questions[_step.questionIndex];

  @override
  void dispose() {
    _surveyScrollController.dispose();
    super.dispose();
  }

  void _moveToStep(int step) {
    if (step < 0 || step >= _steps.length || step == _currentStep) return;
    setState(() => _currentStep = step);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_surveyScrollController.hasClients) {
        _surveyScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _nextQuestion() {
    if (!_answers.containsKey(_question.id)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('답변을 선택해 주세요.')));
      return;
    }
    if (_currentStep == _steps.length - 1) {
      _submit();
    } else {
      _moveToStep(_currentStep + 1);
    }
  }

  Future<void> _submit() async {
    final response = legacyResponseFromScenarios(_answers);
    final score = _engine.evaluate(response);
    final profile = response.toCareProfile();
    final session = AuthScope.maybeOf(context)?.session;
    final userId = session?.user?.id;
    final Future<bool>? historySaveFuture = userId == null
        ? null
        : (widget.historyStore ?? defaultSurveyHistoryStore())
              .save(surveyRecordFromScore(userId: userId, score: score))
              .then((_) => true);
    final guideFuture = (widget.guideService ?? ReadinessGuideService())
        .explain(score.toReadinessResult(profile));
    await Navigator.of(context).push(
      appPageRoute<void>(
        builder: (_) => SurveyResultPage(
          score: score,
          profile: profile,
          guideFuture: guideFuture,
          historySaveFuture: historySaveFuture,
          guest: session?.isGuest == true,
          dogsApi: widget.dogsApi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F8FC),
        centerTitle: true,
        leading: _started
            ? IconButton(
                tooltip: '시작 안내로',
                onPressed: () => setState(() => _started = false),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text(_started ? '준비도 자가점검' : '펫비포'),
        actions: [HomeActionButton(confirmBeforeLeaving: _started)],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_started),
          child: _started ? _scenarioBody() : _welcomeBody(),
        ),
      ),
    );
  }

  Widget _welcomeBody() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _welcomeHero(theme, primary),
              const SizedBox(height: 26),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      '이번 점검에서 살펴봐요',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF263B4D),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '3개 영역 · 30문항',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF71899A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE3ECF2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Column(
                    children: [
                      _welcomePoint(
                        context,
                        icon: Icons.schedule_rounded,
                        title: '생활 준비',
                        detail: '일상에서 마주할 상황을 살펴봐요',
                        meta: '10문항',
                        tint: const Color(0xFFE7F4FA),
                        iconColor: const Color(0xFF4B94BE),
                      ),
                      const Divider(height: 1, indent: 58),
                      _welcomePoint(
                        context,
                        icon: Icons.account_balance_wallet_outlined,
                        title: '경제 준비',
                        detail: '꾸준히 감당할 비용을 확인해요',
                        meta: '10문항',
                        tint: const Color(0xFFE8EFFB),
                        iconColor: const Color(0xFF678BC5),
                      ),
                      const Divider(height: 1, indent: 58),
                      _welcomePoint(
                        context,
                        icon: Icons.favorite_border_rounded,
                        title: '돌봄 책임',
                        detail: '오래 함께할 계획을 돌아봐요',
                        meta: '10문항',
                        tint: const Color(0xFFEEF1FB),
                        iconColor: const Color(0xFF728BC3),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD8EAF4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 19,
                      backgroundColor: Color(0xFFD9EDF7),
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        color: Color(0xFF4B8FB5),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '정답보다 솔직한 마음이 중요해요',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF3D718F),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '각 상황에서 나에게 가장 가까운 선택지를 골라주세요.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF668196),
                              height: 1.4,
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
    );
  }

  Widget _welcomeHero(ThemeData theme, Color primary) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBFE8F5), Color(0xFFC9D8F4)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B83A3).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.25),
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
                  color: Colors.white.withValues(alpha: 0.45),
                  width: 15,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '오늘 시작할 수 있어요',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF3F718C),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '함께할 일상을 미리 그려봐요',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF244B65),
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '생활 · 경제 · 돌봄 준비를 돌아봐요',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF4C6F82),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () => setState(() => _started = true),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                        label: const Text('자가점검 시작하기'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: const Color(0xFF4B94BE),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.68),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 2,
                    ),
                  ),
                  child: Icon(Icons.pets_rounded, color: primary, size: 43),
                ),
              ],
            ),
          ),
          Positioned(
            right: 24,
            top: 26,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFF5B91B5).withValues(alpha: 0.72),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomePoint(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    required String meta,
    required Color tint,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: tint,
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: const Color(0xFF2E4556),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF71899A),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              meta,
              style: theme.textTheme.labelSmall?.copyWith(
                color: iconColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scenarioBody() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                key: const Key('scenarioQuestionPage'),
                controller: _surveyScrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  _sectionHeader(_section, _step.questionIndex + 1),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.015, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _questionCard(_question, _step.questionIndex),
                  ),
                ],
              ),
            ),
          ),
        ),
        _navigationBar(),
      ],
    );
  }

  Widget _navigationBar() {
    final isLastQuestion = _currentStep == _steps.length - 1;
    final hasAnswer = _answers.containsKey(_question.id);
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFE3EDF3))),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B6078).withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      hasAnswer
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 17,
                      color: hasAnswer
                          ? _sectionAccents[_step.sectionIndex]
                          : const Color(0xFF8A9DA9),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        hasAnswer ? '선택한 답변이 반영되었어요' : '가장 가까운 답변 하나를 선택해 주세요',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF71899A),
                        ),
                      ),
                    ),
                    Text(
                      '${_currentStep + 1} / ${_steps.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF8297A5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('surveyPreviousButton'),
                        onPressed: _currentStep == 0
                            ? null
                            : () => _moveToStep(_currentStep - 1),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('이전'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          foregroundColor: const Color(0xFF438FB8),
                          side: const BorderSide(color: Color(0xFFD2E5EF)),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('surveyNextButton'),
                        onPressed: _nextQuestion,
                        icon: Icon(
                          isLastQuestion
                              ? Icons.auto_awesome_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                        label: Text(isLastQuestion ? '결과 확인하기' : '다음'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          backgroundColor: _sectionAccents[_step.sectionIndex],
                          elevation: 2,
                          shadowColor: _sectionAccents[_step.sectionIndex]
                              .withValues(alpha: 0.2),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(ScenarioSection section, int questionNumber) {
    final sectionNumber = (_step.sectionIndex + 1).toString().padLeft(2, '0');
    final accent = _sectionAccents[_step.sectionIndex];
    final tint = _sectionTints[_step.sectionIndex];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, tint.withValues(alpha: 0.62)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tint),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _sectionIcons[_step.sectionIndex],
                  color: accent,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'PART $sectionNumber. ${section.title}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF2D4658),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: tint),
                ),
                child: Text(
                  '$questionNumber/${section.questions.length}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            section.subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF5F7787),
              fontStyle: FontStyle.italic,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '이 영역 진행률',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF708898),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '전체 ${_currentStep + 1}/${_steps.length}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF708898),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: questionNumber / section.questions.length,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFE2EDF3),
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var index = 0; index < scenarioSections.length; index++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == scenarioSections.length - 1 ? 0 : 7,
                    ),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: 6,
                          decoration: BoxDecoration(
                            color: index <= _step.sectionIndex
                                ? accent.withValues(
                                    alpha: index == _step.sectionIndex
                                        ? 1
                                        : 0.55,
                                  )
                                : const Color(0xFFE2EDF3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          scenarioSections[index].title,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: index == _step.sectionIndex
                                    ? const Color(0xFF4B82A1)
                                    : const Color(0xFF93A4AF),
                                fontWeight: index == _step.sectionIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _questionCard(ScenarioQuestion question, int index) {
    final accent = _sectionAccents[_step.sectionIndex];
    final tint = _sectionTints[_step.sectionIndex];
    final hasAnswer = _answers.containsKey(question.id);
    return Container(
      key: Key('scenario_card_${question.id}'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE3EDF3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF48697D).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '질문 ${(index + 1).toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Row(
                  key: ValueKey(hasAnswer),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasAnswer
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 15,
                      color: hasAnswer ? accent : const Color(0xFFA3B2BC),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      hasAnswer ? '선택 완료' : '선택 전',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: hasAnswer ? accent : const Color(0xFF8A9DA9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            question.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: const Color(0xFF263B4D),
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F9FC),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7F0F5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: accent,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    question.prompt,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF526B7C),
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '어떻게 하시겠어요?',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: const Color(0xFF324D60),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '하나 선택',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF8297A5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (
            var optionIndex = 0;
            optionIndex < question.options.length;
            optionIndex++
          )
            _optionTile(question, optionIndex),
        ],
      ),
    );
  }

  Widget _optionTile(ScenarioQuestion question, int optionIndex) {
    final selected = _answers[question.id] == optionIndex;
    final labels = ['A', 'B', 'C'];
    final accent = _sectionAccents[_step.sectionIndex];
    final tint = _sectionTints[_step.sectionIndex];
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Semantics(
        button: true,
        selected: selected,
        label: '선택지 ${labels[optionIndex]}. ${question.options[optionIndex]}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('scenario_${question.id}_option_$optionIndex'),
            borderRadius: BorderRadius.circular(17),
            splashColor: accent.withValues(alpha: 0.08),
            onTap: () => setState(() => _answers[question.id] = optionIndex),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
              decoration: BoxDecoration(
                color: selected ? tint : const Color(0xFFFCFDFE),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: selected ? accent.withValues(alpha: 0.72) : tint,
                  width: selected ? 1.4 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.09),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? accent : tint,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      labels[optionIndex],
                      style: TextStyle(
                        color: selected ? Colors.white : accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      question.options[optionIndex],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF344E5E),
                        height: 1.45,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(selected),
                      color: selected ? accent : const Color(0xFFB4C1C9),
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionStep {
  const _QuestionStep(this.sectionIndex, this.questionIndex);

  final int sectionIndex;
  final int questionIndex;
}
