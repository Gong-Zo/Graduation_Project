/// 60문항 자가점검 UI. 채점은 SurveyEngine, 결과 화면에 점수를 보여주고 견종 추천에도 쓴다.
/// 문항 화면에서 숫자 키로 보기를 고르고, Enter/Space는 다음 버튼과 같다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/auth_scope.dart';
import '../data/abandonment_api_client.dart';
import '../data/dogs_api_client.dart';
import '../data/open_dog_registry_client.dart';
import '../diagnosis/guide/readiness_guide_service.dart';
import '../diagnosis/survey/survey_engine.dart';
import '../diagnosis/survey/survey_history_store.dart';
import '../diagnosis/survey/survey_response.dart';
import 'shared/app_page_route.dart';
import 'shared/home_action_button.dart';
import 'survey_result_page.dart';

/// 안내 → 생활/경제/책임 20문항씩 → 점수·견종 추천. 회원 홈에서만 연다.
class SurveyPage extends StatefulWidget {
  const SurveyPage({
    super.key,
    this.historyStore,
    this.guideService,
    this.dogsApi,
    this.registry,
    this.abandonmentApi,
  });

  /// 테스트에서 메모리 저장소를 넣는다. 없으면 기기 저장소를 쓴다.
  final SurveyHistoryStore? historyStore;
  final ReadinessGuideService? guideService;
  final DogsApiClient? dogsApi;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> {
  static const _engine = SurveyEngine();
  final _surveyScrollController = ScrollController();

  /// 숫자·Enter 단축키가 이 노드로 들어온다. 마우스 입력과는 별개다.
  final _shortcutFocus = FocusNode();
  int _keyboardSlot = 0;
  int _activeKeyboardSlot = 0;
  void Function(int optionIndex)? _applyKeyboardOption;

  WeekdayAlone _weekdayAlone = WeekdayAlone.h4to5;
  int _leaveHour = 8;
  int _leaveMinute = 30;
  int _returnHour = 19;
  int _returnMinute = 0;
  OutingDays _outingDays = OutingDays.d4to5;
  WalkDays _walkDays = WalkDays.d3to4;
  DailyCareTime _dailyCare = DailyCareTime.m60to89;
  Ability _scheduledFeeding = Ability.mostly;
  Ability _indoorPlay = Ability.mostly;
  ToiletPlan _toiletPlan = ToiletPlan.indoor;
  Ability _cleanToilet = Ability.mostly;
  Ability _afterWalkHygiene = Ability.mostly;
  NoiseBurden _noiseBurden = NoiseBurden.some;
  WalkEnvironment _walkEnvironment = WalkEnvironment.some;
  SurveyHousingType _housingType = SurveyHousingType.apartment;
  PetAllowed _petAllowed = PetAllowed.allowed;
  WalkBarrier _walkBarrier = WalkBarrier.overtime;
  DentalCare _dentalCare = DentalCare.weekly2to3;
  NightCare _nightCare = NightCare.someHours;
  WeekdayWeekendGap _weekdayWeekendGap = WeekdayWeekendGap.little;
  SurveyAllergy _allergy = SurveyAllergy.none;
  final Set<LifeBurden> _burdens = {
    LifeBurden.longAbsence,
    LifeBurden.dailyWalk,
  };

  YesNo _canSustainBasicCost = YesNo.yes;
  YesNo _hasSeparateBudget = YesNo.no;
  MonthlyBudget _monthlyBudget = MonthlyBudget.k10to135;
  YesNo _willTrackSpending = YesNo.yes;
  YesNo _willPayOneYear = YesNo.yes;
  YesNo _canCoverRoutineMedical = YesNo.yes;
  EmergencyBand _emergencyFund = EmergencyBand.k10to30;
  YesNo _plannedGroomingBudget = YesNo.no;
  YesNo _canCoverOverrun = YesNo.yes;
  YesNo _canCoverSeniorCost = YesNo.no;
  InitialCost _initialCost = InitialCost.partial;
  IncomeShare _incomeShare = IncomeShare.p5to10;
  IncomeShock _incomeShock = IncomeShock.partial;
  PetInsurance _petInsurance = PetInsurance.no;
  YesNo _canCoverWithLivingCost = YesNo.yes;
  BoardingBudget _boardingDayBudget = BoardingBudget.k2to4;
  CheckupPerYear _checkupPerYear = CheckupPerYear.one;
  YesNo _bigExpenseThisYear = YesNo.yes;
  WhoPays _whoPays = WhoPays.self;
  YesNo _canCoverOngoingVet = YesNo.no;

  PrimaryCarer _primaryCarer = PrimaryCarer.self;
  YesNo _hasWeekdayBackup = YesNo.no;
  YesNo _hasSickBackup = YesNo.no;
  TravelCare _travelCare = TravelCare.none;
  TravelDays _travelDaysPerMonth = TravelDays.d2to3;
  YesNo _checkedBoarding = YesNo.no;
  YesNo _tookPreEducation = YesNo.no;
  AppliedEducation _appliedEducation = AppliedEducation.notTaken;
  YesNo _hasTenYearPlan = YesNo.no;
  YesNo _hasMoveJobPlan = YesNo.no;
  YesNo _knowsEmergencyClinic = YesNo.no;
  YesNo _knowsNightClinic = YesNo.no;
  YesNo _knowsLegalDuty = YesNo.yes;
  YesNo _knowsBehaviorHelp = YesNo.no;
  YesNo _knowsHealthResponse = YesNo.no;
  HouseholdSize _householdSize = HouseholdSize.one;
  YesNo _hasNoSupportPlan = YesNo.no;
  YesNo _assignedDailyWalker = YesNo.yes;
  HouseholdConsent _hasHouseholdConsent = HouseholdConsent.livesAlone;
  YesNo _willKeepDespiteProblems = YesNo.yes;

  bool _started = false;
  bool _isSubmitting = false;
  int _surveySection = 0;

  @override
  void dispose() {
    _shortcutFocus.dispose();
    _surveyScrollController.dispose();
    super.dispose();
  }

  /// 안내 화면의 시작 버튼, 문항의 다음/결과 확인과 같은 동작.
  void _activatePrimary() {
    if (_isSubmitting) return;
    if (!_started) {
      setState(() => _started = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _shortcutFocus.requestFocus();
      });
      return;
    }
    if (_surveySection < 2) {
      _moveToSurveySection(_surveySection + 1);
    } else {
      _submit();
    }
  }

  /// 1이 첫 보기. 숫자 키와 넘패드 모두 받는다. 0은 10번째 보기.
  int? _optionIndexForKey(LogicalKeyboardKey key) {
    const digits = <LogicalKeyboardKey>[
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
      LogicalKeyboardKey.digit0,
    ];
    const numpad = <LogicalKeyboardKey>[
      LogicalKeyboardKey.numpad1,
      LogicalKeyboardKey.numpad2,
      LogicalKeyboardKey.numpad3,
      LogicalKeyboardKey.numpad4,
      LogicalKeyboardKey.numpad5,
      LogicalKeyboardKey.numpad6,
      LogicalKeyboardKey.numpad7,
      LogicalKeyboardKey.numpad8,
      LogicalKeyboardKey.numpad9,
      LogicalKeyboardKey.numpad0,
    ];
    final digitAt = digits.indexOf(key);
    if (digitAt >= 0) return digitAt;
    final numpadAt = numpad.indexOf(key);
    if (numpadAt >= 0) return numpadAt;
    return null;
  }

  /// 수정 키와 함께 누른 입력은 브라우저·OS 단축키에 맡긴다.
  bool get _hasModifierKey {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    return pressed.contains(LogicalKeyboardKey.controlLeft) ||
        pressed.contains(LogicalKeyboardKey.controlRight) ||
        pressed.contains(LogicalKeyboardKey.altLeft) ||
        pressed.contains(LogicalKeyboardKey.altRight) ||
        pressed.contains(LogicalKeyboardKey.metaLeft) ||
        pressed.contains(LogicalKeyboardKey.metaRight) ||
        pressed.contains(LogicalKeyboardKey.shiftLeft) ||
        pressed.contains(LogicalKeyboardKey.shiftRight);
  }

  /// 숫자로 현재 문항 보기를 고르고, Enter/Space는 다음을 누른 것과 같다.
  KeyEventResult _onSurveyKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (_hasModifierKey) return KeyEventResult.ignored;
    final optionIndex = _optionIndexForKey(event.logicalKey);
    if (optionIndex != null) {
      final apply = _applyKeyboardOption;
      if (apply == null) return KeyEventResult.ignored;
      apply(optionIndex);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _activatePrimary();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _bindKeyboardChoice<T>(Map<T, String> items, ValueChanged<T> onChanged) {
    _applyKeyboardOption = (index) {
      if (index < 0 || index >= items.length) return;
      setState(() => onChanged(items.keys.elementAt(index)));
    };
  }

  /// 20문항 단위 페이지를 바꾸고 스크롤을 맨 위로 올린다.
  void _moveToSurveySection(int section) {
    setState(() {
      _surveySection = section;
      _activeKeyboardSlot = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_surveyScrollController.hasClients) {
        _surveyScrollController.jumpTo(0);
      }
    });
  }

  /// 응답을 SurveyEngine에 넣고, 로그인한 회원이면 기기 기록에 남긴다.
  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final response = SurveyResponse(
        life: LifeAnswers(
          weekdayAlone: _weekdayAlone,
          leaveHour: _leaveHour,
          leaveMinute: _leaveMinute,
          returnHour: _returnHour,
          returnMinute: _returnMinute,
          outingDays: _outingDays,
          walkDays: _walkDays,
          dailyCare: _dailyCare,
          scheduledFeeding: _scheduledFeeding,
          indoorPlay: _indoorPlay,
          toiletPlan: _toiletPlan,
          cleanToilet: _cleanToilet,
          afterWalkHygiene: _afterWalkHygiene,
          noiseBurden: _noiseBurden,
          walkEnvironment: _walkEnvironment,
          housingType: _housingType,
          petAllowed: _petAllowed,
          walkBarrier: _walkBarrier,
          dentalCare: _dentalCare,
          nightCare: _nightCare,
          weekdayWeekendGap: _weekdayWeekendGap,
          allergy: _allergy,
          burdens: _burdens.toList(),
        ),
        economy: EconomyAnswers(
          canSustainBasicCost: _canSustainBasicCost,
          hasSeparateBudget: _hasSeparateBudget,
          monthlyBudget: _monthlyBudget,
          willTrackSpending: _willTrackSpending,
          willPayOneYear: _willPayOneYear,
          canCoverRoutineMedical: _canCoverRoutineMedical,
          emergencyFund: _emergencyFund,
          plannedGroomingBudget: _plannedGroomingBudget,
          canCoverOverrun: _canCoverOverrun,
          canCoverSeniorCost: _canCoverSeniorCost,
          initialCost: _initialCost,
          incomeShare: _incomeShare,
          incomeShock: _incomeShock,
          petInsurance: _petInsurance,
          canCoverWithLivingCost: _canCoverWithLivingCost,
          boardingDayBudget: _boardingDayBudget,
          checkupPerYear: _checkupPerYear,
          bigExpenseThisYear: _bigExpenseThisYear,
          whoPays: _whoPays,
          canCoverOngoingVet: _canCoverOngoingVet,
        ),
        responsibility: ResponsibilityAnswers(
          primaryCarer: _primaryCarer,
          hasWeekdayBackup: _hasWeekdayBackup,
          hasSickBackup: _hasSickBackup,
          travelCare: _travelCare,
          travelDaysPerMonth: _travelDaysPerMonth,
          checkedBoarding: _checkedBoarding,
          tookPreEducation: _tookPreEducation,
          appliedEducation: _appliedEducation,
          hasTenYearPlan: _hasTenYearPlan,
          hasMoveJobPlan: _hasMoveJobPlan,
          knowsEmergencyClinic: _knowsEmergencyClinic,
          knowsNightClinic: _knowsNightClinic,
          knowsLegalDuty: _knowsLegalDuty,
          knowsBehaviorHelp: _knowsBehaviorHelp,
          knowsHealthResponse: _knowsHealthResponse,
          householdSize: _householdSize,
          hasNoSupportPlan: _hasNoSupportPlan,
          assignedDailyWalker: _assignedDailyWalker,
          hasHouseholdConsent: _hasHouseholdConsent,
          willKeepDespiteProblems: _willKeepDespiteProblems,
        ),
      );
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
      if (!mounted) return;
      await Navigator.of(context).push(
        appPageRoute<void>(
          builder: (_) => SurveyResultPage(
            score: score,
            profile: profile,
            guideFuture: guideFuture,
            historySaveFuture: historySaveFuture,
            guest: session?.isGuest == true,
            dogsApi: widget.dogsApi,
            registry: widget.registry,
            abandonmentApi: widget.abandonmentApi,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) _applyKeyboardOption = null;
    return Focus(
      focusNode: _shortcutFocus,
      autofocus: true,
      onKeyEvent: _onSurveyKey,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F8FC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF3F8FC),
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
        body: _started ? _surveyBody() : _welcomeBody(),
      ),
    );
  }

  /// 시작 전 안내. 점수는 아직 계산하지 않는다.
  Widget _welcomeBody() {
    final theme = Theme.of(context);
    const primary = Color(0xFF438FB8);
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                height: 230,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FB),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 20,
                      right: 24,
                      child: Icon(
                        Icons.auto_awesome,
                        color: primary.withValues(alpha: 0.35),
                        size: 28,
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 28,
                      child: Icon(
                        Icons.circle,
                        color: const Color(0xFFD6EAF4).withValues(alpha: 0.7),
                        size: 40,
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.pets, size: 52, color: primary),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '함께할 일상을 미리 그려봐요',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF263B4D),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                '반려견 맞이를 위한\n준비도 자가점검',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: const Color(0xFF263B4D),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '정답을 고르는 시험이 아니에요. 지금의 생활을 차근차근 돌아보고, 미리 준비하면 좋을 점을 확인해 보세요.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.5,
                  color: const Color(0xFF5F7787),
                ),
              ),
              const SizedBox(height: 22),
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE3ECF2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _welcomePoint(
                        context,
                        icon: Icons.schedule_rounded,
                        title: '생활 준비',
                        detail: '산책과 돌봄 시간을 살펴봐요',
                      ),
                      const Divider(height: 24),
                      _welcomePoint(
                        context,
                        icon: Icons.account_balance_wallet_outlined,
                        title: '경제 준비',
                        detail: '꾸준한 양육비와 예산을 확인해요',
                      ),
                      const Divider(height: 24),
                      _welcomePoint(
                        context,
                        icon: Icons.favorite_border_rounded,
                        title: '돌봄 준비',
                        detail: '긴 시간 함께할 계획을 돌아봐요',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _activatePrimary,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  '자가점검 시작하기',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '생활 · 경제 · 책임 영역을 함께 점검합니다',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF7A8790),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomePoint(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
  }) {
    const primary = Color(0xFF438FB8);
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFEAF5FB),
          child: Icon(icon, color: primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(detail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Icon(Icons.check_circle, color: primary, size: 20),
      ],
    );
  }

  /// 생활·경제·책임 문항. _surveySection이 페이지 번호다.
  Widget _surveyBody() {
    const sectionNames = ['생활', '경제', '돌봄 책임'];
    return Column(
      children: [
        _surveyProgressCard(sectionNames),
        Expanded(child: _surveyQuestions()),
        _surveyFooter(sectionNames),
      ],
    );
  }

  Widget _surveyQuestions() {
    _keyboardSlot = 0;
    return ListView(
      controller: _surveyScrollController,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        if (_surveySection == 0) ...[
          _sectionTitle('A. 생활'),
          _drop('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?', _weekdayAlone, {
            WeekdayAlone.under1: '1시간 미만',
            WeekdayAlone.h1to2: '1~2시간',
            WeekdayAlone.h2to3: '2~3시간',
            WeekdayAlone.h3to4: '3~4시간',
            WeekdayAlone.h4to5: '4~5시간',
            WeekdayAlone.h5plus: '5시간 이상',
          }, (v) => _weekdayAlone = v),
          _timeRow(),
          _drop('3. 일주일에 외출하는 날은 며칠인가요?', _outingDays, {
            OutingDays.d0to1: '0~1일',
            OutingDays.d2to3: '2~3일',
            OutingDays.d4to5: '4~5일',
            OutingDays.d6to7: '6~7일',
          }, (v) => _outingDays = v),
          _drop('4. 일주일에 며칠 산책할 수 있나요?', _walkDays, {
            WalkDays.everyday: '매일',
            WalkDays.d5to6: '주 5~6일',
            WalkDays.d3to4: '주 3~4일',
            WalkDays.d1to2: '주 1~2일',
            WalkDays.hard: '실천하기 어려움',
          }, (v) => _walkDays = v),
          _drop('5. 하루에 반려견을 직접 돌볼 수 있는 시간은 얼마나 되나요?', _dailyCare, {
            DailyCareTime.under30: '30분 미만',
            DailyCareTime.m30to59: '30~59분',
            DailyCareTime.m60to89: '60~89분',
            DailyCareTime.m90to119: '90~119분',
            DailyCareTime.m120plus: '120분 이상',
            DailyCareTime.unknown: '판단하기 어려움',
          }, (v) => _dailyCare = v),
          _drop(
            '6. 정해진 시간에 맞춰 밥을 줄 수 있나요?',
            _scheduledFeeding,
            _ability,
            (v) => _scheduledFeeding = v,
          ),
          _drop(
            '7. 실내 놀이와 훈련을 꾸준히 할 수 있나요?',
            _indoorPlay,
            _ability,
            (v) => _indoorPlay = v,
          ),
          _drop('8. 배변은 주로 어디에서 하도록 계획하고 있나요?', _toiletPlan, {
            ToiletPlan.indoor: '실내 배변 중심',
            ToiletPlan.mostlyIndoor: '주로 실내·일부 실외',
            ToiletPlan.mixed: '실내외 병행',
            ToiletPlan.outdoor: '주로 실외',
            ToiletPlan.undecided: '미정',
          }, (v) => _toiletPlan = v),
          _drop(
            '9. 배변 후 바로 주변을 청소할 수 있나요?',
            _cleanToilet,
            _ability3,
            (v) => _cleanToilet = v,
          ),
          _drop(
            '10. 산책 후 발과 몸을 바로 닦아줄 수 있나요?',
            _afterWalkHygiene,
            _ability3,
            (v) => _afterWalkHygiene = v,
          ),
          _drop('11. 반려견의 짖음 등 소음이 어느 정도 부담되나요?', _noiseBurden, {
            NoiseBurden.none: '부담이 거의 없음',
            NoiseBurden.some: '어느 정도 부담됨',
            NoiseBurden.high: '부담이 큼',
            NoiseBurden.unknown: '판단하기 어려움',
          }, (v) => _noiseBurden = v),
          _drop('12. 집 주변에 산책하기 좋은 환경이 있나요?', _walkEnvironment, {
            WalkEnvironment.enough: '충분함',
            WalkEnvironment.some: '어느 정도 마련되어 있음',
            WalkEnvironment.lacking: '부족함',
            WalkEnvironment.unchecked: '확인하지 못함',
          }, (v) => _walkEnvironment = v),
          _drop('13. 현재 거주하는 주거 형태는 무엇인가요?', _housingType, {
            SurveyHousingType.studio: '원룸',
            SurveyHousingType.officetel: '오피스텔',
            SurveyHousingType.apartment: '아파트',
            SurveyHousingType.house: '주택',
            SurveyHousingType.other: '기타',
          }, (v) => _housingType = v),
          _drop('14. 현재 거주지에서 반려동물을 키울 수 있나요?', _petAllowed, {
            PetAllowed.allowed: '가능',
            PetAllowed.unknown: '모름',
            PetAllowed.forbidden: '불가',
          }, (v) => _petAllowed = v),
          _drop('15. 산책을 꾸준히 하기 어려워질 수 있는 이유는 무엇인가요?', _walkBarrier, {
            WalkBarrier.overtime: '야근·학업',
            WalkBarrier.weather: '날씨',
            WalkBarrier.fatigue: '피로',
            WalkBarrier.health: '건강 문제',
            WalkBarrier.noHelper: '대신 돌봐줄 사람 부족',
            WalkBarrier.noPlace: '산책 장소 부족',
            WalkBarrier.none: '특별히 예상되는 어려움 없음',
          }, (v) => _walkBarrier = v),
          _drop('16. 반려견의 양치 등 구강 관리를 얼마나 자주 할 수 있나요?', _dentalCare, {
            DentalCare.daily: '매일 가능',
            DentalCare.weekly2to3: '주 2~3회 가능',
            DentalCare.weekly1: '주 1회 정도 가능',
            DentalCare.hard: '꾸준한 관리가 어려움',
            DentalCare.unknown: '방법을 잘 모름',
          }, (v) => _dentalCare = v),
          _drop('17. 밤에 반려견을 돌봐야 할 때 대응할 수 있나요?', _nightCare, {
            NightCare.always: '언제든 대응 가능',
            NightCare.someHours: '일부 시간대에만 가능',
            NightCare.hard: '대응이 어려울 수 있음',
            NightCare.needsHelp: '함께 대응할 사람이 필요함',
          }, (v) => _nightCare = v),
          _drop('18. 평일과 주말의 생활 패턴은 얼마나 다른가요?', _weekdayWeekendGap, {
            WeekdayWeekendGap.same: '거의 같음',
            WeekdayWeekendGap.little: '조금 다름',
            WeekdayWeekendGap.much: '많이 다름',
          }, (v) => _weekdayWeekendGap = v),
          _drop('19. 반려견과 함께 지내는 사람에게 알레르기가 있나요?', _allergy, {
            SurveyAllergy.none: '없음',
            SurveyAllergy.mild: '약함',
            SurveyAllergy.severe: '심함',
            SurveyAllergy.unchecked: '아직 확인 안 함',
          }, (v) => _allergy = v),
          _questionCard(
            '20. 반려견을 돌보며 가장 부담될 것 같은 생활 요소는 무엇인가요?',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '최대 3개 선택',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7A8790),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_burdens.length}/3 선택',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF438FB8),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final entry in {
                      LifeBurden.longAbsence: '장시간 외출',
                      LifeBurden.dailyWalk: '매일 산책',
                      LifeBurden.toilet: '배변 관리',
                      LifeBurden.noise: '소음 문제',
                      LifeBurden.alone: '혼자 돌보는 부담',
                      LifeBurden.play: '놀이·훈련 시간',
                      LifeBurden.hygiene: '위생 관리',
                      LifeBurden.sleep: '수면 방해',
                      LifeBurden.other: '기타',
                    }.entries)
                      FilterChip(
                        label: Text(entry.value),
                        selected: _burdens.contains(entry.key),
                        selectedColor: const Color(0xFFEAF5FB),
                        checkmarkColor: const Color(0xFF438FB8),
                        side: BorderSide(
                          color: _burdens.contains(entry.key)
                              ? const Color(0xFF438FB8)
                              : const Color(0xFFE3ECF2),
                        ),
                        onSelected: (selected) {
                          if (selected && _burdens.length >= 3) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('최대 3개까지 선택할 수 있어요.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            return;
                          }
                          setState(() {
                            if (selected) {
                              _burdens.add(entry.key);
                            } else {
                              _burdens.remove(entry.key);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (_surveySection == 1) ...[
          _sectionTitle('B. 경제적 준비'),
          _drop(
            '1. 반려견의 기본 양육비를 꾸준히 감당할 수 있나요?',
            _canSustainBasicCost,
            _yesNo,
            (v) => _canSustainBasicCost = v,
          ),
          _drop(
            '2. 매달 반려견 양육비를 위한 예산을 따로 마련할 수 있나요?',
            _hasSeparateBudget,
            _yesNo,
            (v) => _hasSeparateBudget = v,
          ),
          _drop('3. 병원비를 제외한 한 달 양육비로 얼마를 쓸 수 있나요?', _monthlyBudget, {
            MonthlyBudget.under3: '3만 미만',
            MonthlyBudget.k3to5: '3~5만',
            MonthlyBudget.k5to7: '5~7만',
            MonthlyBudget.k7to10: '7~10만',
            MonthlyBudget.k10to135: '10~13.5만',
            MonthlyBudget.k135plus: '13.5만 이상',
          }, (v) => _monthlyBudget = v),
          _drop(
            '4. 반려견 양육비 지출을 기록하거나 점검할 계획이 있나요?',
            _willTrackSpending,
            _yesNo,
            (v) => _willTrackSpending = v,
          ),
          _drop(
            '5. 앞으로 1년 이상 양육비를 계속 부담할 계획인가요?',
            _willPayOneYear,
            _yesNo,
            (v) => _willPayOneYear = v,
          ),
          _drop(
            '6. 정기적인 검진과 예방접종 비용을 감당할 수 있나요?',
            _canCoverRoutineMedical,
            _yesNo,
            (v) => _canCoverRoutineMedical = v,
          ),
          _drop('7. 갑작스러운 병원비에 대비해 마련한 비상금은 얼마인가요?', _emergencyFund, {
            EmergencyBand.under10: '10만 미만',
            EmergencyBand.k10to30: '10~30만',
            EmergencyBand.k30to50: '30~50만',
            EmergencyBand.k50plus: '50만 이상',
            EmergencyBand.none: '없음',
          }, (v) => _emergencyFund = v),
          _drop(
            '8. 반려견 미용 비용을 위한 예산을 마련할 계획인가요?',
            _plannedGroomingBudget,
            _yesNo,
            (v) => _plannedGroomingBudget = v,
          ),
          _drop(
            '9. 예상보다 양육비가 늘어나면 추가 비용을 감당할 수 있나요?',
            _canCoverOverrun,
            _yesNo,
            (v) => _canCoverOverrun = v,
          ),
          _drop(
            '10. 반려견이 나이가 들어 의료비가 늘어도 감당할 수 있나요?',
            _canCoverSeniorCost,
            _yesNo,
            (v) => _canCoverSeniorCost = v,
          ),
          _drop('11. 입양 초기에 필요한 비용을 어느 정도 마련할 수 있나요?', _initialCost, {
            InitialCost.full: '전액 가능',
            InitialCost.partial: '일부 가능',
            InitialCost.hard: '어려움',
          }, (v) => _initialCost = v),
          _drop('12. 월 소득에서 반려견 양육비가 차지하는 비중은 얼마인가요?', _incomeShare, {
            IncomeShare.under5: '5% 미만',
            IncomeShare.p5to10: '5~10%',
            IncomeShare.p10plus: '10% 이상',
            IncomeShare.unknown: '모름',
          }, (v) => _incomeShare = v),
          _drop('13. 소득이 줄어들어도 반려견 양육비를 유지할 수 있나요?', _incomeShock, {
            IncomeShock.maintain: '유지',
            IncomeShock.partial: '일부',
            IncomeShock.hard: '어려움',
          }, (v) => _incomeShock = v),
          _drop('14. 반려동물 보험에 가입했거나 가입할 계획이 있나요?', _petInsurance, {
            PetInsurance.yesOrPlan: '들었거나 들 계획',
            PetInsurance.no: '없음',
          }, (v) => _petInsurance = v),
          _drop(
            '15. 양육비와 현재 생활비를 함께 감당할 수 있나요?',
            _canCoverWithLivingCost,
            _yesNo,
            (v) => _canCoverWithLivingCost = v,
          ),
          _drop('16. 하루 돌봄을 맡기는 비용으로 얼마까지 쓸 수 있나요?', _boardingDayBudget, {
            BoardingBudget.under2: '2만 미만',
            BoardingBudget.k2to4: '2~4만',
            BoardingBudget.k4to6: '4~6만',
            BoardingBudget.k6plus: '6만 이상',
            BoardingBudget.unknown: '모름',
          }, (v) => _boardingDayBudget = v),
          _drop('17. 정기 건강검진을 1년에 몇 번 할 계획인가요?', _checkupPerYear, {
            CheckupPerYear.zero: '0회',
            CheckupPerYear.one: '1회',
            CheckupPerYear.two: '2회',
            CheckupPerYear.threePlus: '3회 이상',
          }, (v) => _checkupPerYear = v),
          _drop(
            '18. 올해 반려견 양육비 외에 큰 지출이 예정되어 있나요?',
            _bigExpenseThisYear,
            _yesNo,
            (v) => _bigExpenseThisYear = v,
          ),
          _drop('19. 반려견 양육비는 주로 누가 부담하나요?', _whoPays, {
            WhoPays.self: '본인이 거의 다 냄',
            WhoPays.family: '가족과 나눔',
          }, (v) => _whoPays = v),
          _drop(
            '20. 지속적인 동물병원 치료비가 발생해도 감당할 수 있나요?',
            _canCoverOngoingVet,
            _yesNo,
            (v) => _canCoverOngoingVet = v,
          ),
        ],
        if (_surveySection == 2) ...[
          _sectionTitle('C. 돌봄 책임 계획'),
          _drop('1. 주로 누가 반려견을 돌볼 예정인가요?', _primaryCarer, {
            PrimaryCarer.self: '본인',
            PrimaryCarer.familyShare: '가족과 나눔',
            PrimaryCarer.service: '돌봄 서비스',
          }, (v) => _primaryCarer = v),
          _drop(
            '2. 평일 낮에 대신 돌봐줄 사람이 있나요?',
            _hasWeekdayBackup,
            _yesNo,
            (v) => _hasWeekdayBackup = v,
          ),
          _drop(
            '3. 보호자가 아플 때 대신 돌봐줄 사람이나 방법이 있나요?',
            _hasSickBackup,
            _yesNo,
            (v) => _hasSickBackup = v,
          ),
          _drop('4. 여행이나 외박 중 반려견은 누가 돌볼 예정인가요?', _travelCare, {
            TravelCare.together: '동반',
            TravelCare.family: '가족·지인',
            TravelCare.boarding: '위탁',
            TravelCare.none: '아직 없음',
          }, (v) => _travelCare = v),
          _drop('5. 한 달에 반려견과 떨어져 외박하는 날은 며칠인가요?', _travelDaysPerMonth, {
            TravelDays.d0to1: '0~1일',
            TravelDays.d2to3: '2~3일',
            TravelDays.d4to5: '4~5일',
            TravelDays.d6plus: '6일 이상',
          }, (v) => _travelDaysPerMonth = v),
          _drop(
            '6. 여행 중 맡길 수 있는 위탁 시설을 알아보았나요?',
            _checkedBoarding,
            _yesNo,
            (v) => _checkedBoarding = v,
          ),
          _drop(
            '7. 입양 전에 반려견 돌봄 교육을 받은 적이 있나요?',
            _tookPreEducation,
            _yesNo,
            (v) => _tookPreEducation = v,
          ),
          _drop('8. 교육에서 배운 내용을 돌봄 계획에 반영했나요?', _appliedEducation, {
            AppliedEducation.yes: '반영함',
            AppliedEducation.no: '반영하지 않음',
            AppliedEducation.notTaken: '교육을 듣지 않음',
          }, (v) => _appliedEducation = v),
          _drop(
            '9. 반려견과 10년 이상 함께할 계획을 세웠나요?',
            _hasTenYearPlan,
            _yesNo,
            (v) => _hasTenYearPlan = v,
          ),
          _drop(
            '10. 이사하거나 취업한 뒤에도 계속 돌볼 계획인가요?',
            _hasMoveJobPlan,
            _yesNo,
            (v) => _hasMoveJobPlan = v,
          ),
          _drop(
            '11. 가까운 응급 동물병원의 위치를 알고 있나요?',
            _knowsEmergencyClinic,
            _yesNo,
            (v) => _knowsEmergencyClinic = v,
          ),
          _drop(
            '12. 야간이나 휴일에 진료하는 동물병원을 알고 있나요?',
            _knowsNightClinic,
            _yesNo,
            (v) => _knowsNightClinic = v,
          ),
          _drop(
            '13. 반려견 보호자가 지켜야 할 법적 의무를 알고 있나요?',
            _knowsLegalDuty,
            _yesNo,
            (v) => _knowsLegalDuty = v,
          ),
          _drop(
            '14. 문제행동이 생겼을 때 도움을 받을 전문가를 알고 있나요?',
            _knowsBehaviorHelp,
            _yesNo,
            (v) => _knowsBehaviorHelp = v,
          ),
          _drop(
            '15. 반려견의 건강 이상에 어떻게 대처해야 하는지 알고 있나요?',
            _knowsHealthResponse,
            _yesNo,
            (v) => _knowsHealthResponse = v,
          ),
          _drop('16. 반려견과 함께 사는 사람은 몇 명인가요?', _householdSize, {
            HouseholdSize.one: '1명',
            HouseholdSize.two: '2명',
            HouseholdSize.threePlus: '3명 이상',
          }, (v) => _householdSize = v),
          _drop(
            '17. 가족이 돌봄에 협조하기 어려울 때 대안이 있나요?',
            _hasNoSupportPlan,
            _yesNo,
            (v) => _hasNoSupportPlan = v,
          ),
          _drop(
            '18. 매일 산책을 담당할 사람을 정했나요?',
            _assignedDailyWalker,
            _yesNo,
            (v) => _assignedDailyWalker = v,
          ),
          _drop('19. 함께 사는 사람 모두 반려견 입양에 동의하나요?', _hasHouseholdConsent, {
            HouseholdConsent.yes: '동의함',
            HouseholdConsent.no: '동의 없음',
            HouseholdConsent.livesAlone: '혼자 거주',
          }, (v) => _hasHouseholdConsent = v),
          _drop(
            '20. 질병이나 행동 문제로 돌봄이 어려워져도 끝까지 책임질 계획인가요?',
            _willKeepDespiteProblems,
            _yesNo,
            (v) => _willKeepDespiteProblems = v,
          ),
        ],
      ],
    );
  }

  Widget _surveyProgressCard(List<String> sectionNames) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE3ECF2)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '준비도 체크',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF438FB8),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '0${_surveySection + 1} / 03',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF7A8790),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '현재 생활을 기준으로 답해 주세요',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '생활·경제·돌봄 책임, 세 영역을 차례대로 살펴봅니다.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF5F7787),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var index = 0; index < sectionNames.length; index++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == sectionNames.length - 1 ? 0 : 6,
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                minHeight: 6,
                                value: index <= _surveySection ? 1 : 0,
                                backgroundColor: const Color(0xFFE3ECF2),
                                color: const Color(0xFF438FB8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              sectionNames[index],
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: index == _surveySection
                                    ? const Color(0xFF438FB8)
                                    : const Color(0xFF7A8790),
                                fontWeight: index == _surveySection
                                    ? FontWeight.bold
                                    : FontWeight.normal,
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
        ),
      ),
    );
  }

  Widget _surveyFooter(List<String> sectionNames) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
        decoration: const BoxDecoration(
          color: Color(0xFFF3F8FC),
          border: Border(top: BorderSide(color: Color(0xFFE3ECF2))),
        ),
        child: Row(
          children: [
            if (_surveySection > 0) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _moveToSurveySection(_surveySection - 1),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: const Color(0xFF438FB8),
                    side: const BorderSide(color: Color(0xFF438FB8)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('이전'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: _surveySection == 0 ? 1 : 2,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _activatePrimary,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF438FB8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _surveySection == sectionNames.length - 1
                            ? '결과 확인하기'
                            : '다음',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _yesNo = {YesNo.yes: '예', YesNo.no: '아니요'};
  static const _ability = {
    Ability.full: '충분히 가능',
    Ability.mostly: '대체로 가능',
    Ability.hard: '어려울 수 있음',
    Ability.unknown: '판단하기 어려움',
  };
  static const _ability3 = {
    Ability.full: '항상 가능',
    Ability.mostly: '대체로 가능',
    Ability.hard: '어려울 수 있음',
  };

  Widget _sectionTitle(String text) {
    final (icon, subtitle) = switch (text) {
      'A. 생활' => (Icons.wb_sunny_outlined, '하루의 생활 리듬과 돌봄 시간을 살펴봐요'),
      'B. 경제적 준비' => (
        Icons.account_balance_wallet_outlined,
        '꾸준히 감당할 수 있는 비용을 확인해요',
      ),
      _ => (Icons.favorite_border_rounded, '오래 함께하기 위한 책임과 계획을 살펴봐요'),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF5FB),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(icon, color: const Color(0xFF438FB8)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF263B4D),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF5F7787),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeRow() {
    return _questionCard(
      '2. 평소 외출하고 귀가하는 시각은 언제인가요?',
      Row(
        children: [
          Expanded(
            child: _timeGroup(
              '외출',
              _leaveHour,
              _leaveMinute,
              (v) => _leaveHour = v,
              (v) => _leaveMinute = v,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _timeGroup(
              '귀가 시각',
              _returnHour,
              _returnMinute,
              (v) => _returnHour = v,
              (v) => _returnMinute = v,
            ),
          ),
        ],
      ),
    );
  }

  Widget _questionCard(String title, Widget child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE3ECF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF263B4D),
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  InputDecoration _surveyInputDecoration({
    EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 12,
    ),
  }) {
    const borderSide = BorderSide(color: Color(0xFFE0EBF2));
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF9FCFE),
      contentPadding: contentPadding,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: borderSide,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: borderSide,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF438FB8), width: 1.5),
      ),
    );
  }

  Widget _timeGroup(
    String label,
    int hour,
    int minute,
    ValueChanged<int> onHourChanged,
    ValueChanged<int> onMinuteChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: const Color(0xFF5F7787)),
          ),
        ),
        Row(
          children: [
            Expanded(child: _hourDrop(hour, onHourChanged)),
            const SizedBox(width: 6),
            Expanded(child: _minuteDrop(minute, onMinuteChanged)),
          ],
        ),
      ],
    );
  }

  Widget _hourDrop(int value, ValueChanged<int> onChanged) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: _surveyInputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      ),
      iconSize: 18,
      items: [
        for (var h = 0; h < 24; h++)
          DropdownMenuItem(value: h, child: Text('$h시')),
      ],
      onChanged: (v) {
        if (v != null) setState(() => onChanged(v));
      },
    );
  }

  Widget _minuteDrop(int value, ValueChanged<int> onChanged) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: _surveyInputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      ),
      iconSize: 18,
      items: const [
        DropdownMenuItem(value: 0, child: Text('00분')),
        DropdownMenuItem(value: 30, child: Text('30분')),
      ],
      onChanged: (v) {
        if (v != null) setState(() => onChanged(v));
      },
    );
  }

  Widget _drop<T>(
    String label,
    T value,
    Map<T, String> items,
    ValueChanged<T> onChanged,
  ) {
    final slot = _keyboardSlot++;
    if (slot == _activeKeyboardSlot) {
      _bindKeyboardChoice(items, onChanged);
    }
    return _questionCard(
      label,
      Focus(
        onFocusChange: (hasFocus) {
          if (hasFocus && _activeKeyboardSlot != slot) {
            setState(() => _activeKeyboardSlot = slot);
          }
        },
        child: DropdownButtonFormField<T>(
          key: ValueKey('$label-$value'),
          initialValue: value,
          isExpanded: true,
          decoration: _surveyInputDecoration(),
          items: [
            for (final entry in items.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (selected) {
            if (selected != null) setState(() => onChanged(selected));
          },
        ),
      ),
    );
  }
}
