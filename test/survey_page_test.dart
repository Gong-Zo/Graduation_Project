// 자가점검의 부드러운 상호작용과 결과 연동을 검증한다.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/auth/auth_controller.dart';
import 'package:flutter_application_1/auth/auth_models.dart';
import 'package:flutter_application_1/auth/auth_scope.dart';
import 'package:flutter_application_1/auth/auth_service.dart';
import 'package:flutter_application_1/auth/auth_store.dart';
import 'package:flutter_application_1/data/dogs_api_client.dart';
import 'package:flutter_application_1/diagnosis/guide/gemini_guide_client.dart';
import 'package:flutter_application_1/diagnosis/guide/readiness_guide_service.dart';
import 'package:flutter_application_1/diagnosis/survey/survey_history_store.dart';
import 'package:flutter_application_1/diagnosis/survey/scenario_questions.dart';
import 'package:flutter_application_1/ui/survey_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('시작 전 안내에서 자가점검을 시작할 수 있다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    expect(find.text('함께할 일상을 미리 그려봐요'), findsOneWidget);
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('준비도 자가점검'), findsOneWidget);
    expect(find.text('PART 01. 생활'), findsOneWidget);
  });

  testWidgets('홈 확인 팝업은 문항 시작 후에만 나타난다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const SurveyPage()),
              ),
              child: const Text('자가진단 열기'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('자가진단 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsNothing);
    expect(find.text('자가진단 열기'), findsOneWidget);
  });

  testWidgets('문항을 시작한 뒤에는 홈으로 나가기 전에 확인한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsOneWidget);

    await tester.tap(find.text('아니요'));
    await tester.pumpAndSettle();
    expect(find.text('PART 01. 생활'), findsOneWidget);
  });

  testWidgets('한 문항씩 이동하며 이전 답변을 유지한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('1/10'), findsOneWidget);
    expect(find.byKey(const Key('scenario_card_life_01')), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('surveyPreviousButton')))
          .onPressed,
      isNull,
    );

    final firstAnswer = find.byKey(const Key('scenario_life_01_option_0'));
    await tester.tap(firstAnswer);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('surveyNextButton')));
    await tester.pumpAndSettle();

    expect(find.text('2/10'), findsOneWidget);
    expect(find.byKey(const Key('scenario_card_life_02')), findsOneWidget);
    await tester.tap(find.byKey(const Key('surveyPreviousButton')));
    await tester.pumpAndSettle();

    expect(find.text('PART 01. 생활'), findsOneWidget);
    expect(find.text('1/10'), findsOneWidget);
    expect(
      find.descendant(
        of: firstAnswer,
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('회원 결과에 안내와 기록을 표시하고 홈·견종 추천으로 이동한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = AuthController(
      AuthService(MemoryAuthStore(const AuthSnapshot(onboardingDone: true))),
      autoLoginTestAccount: true,
    );
    await auth.bootstrap();
    final historyStore = MemorySurveyHistoryStore();
    final dogsApi = DogsApiClient(
      apiKey: 'test',
      client: MockClient((_) async => http.Response(jsonEncode([]), 200)),
    );
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text('테스트 홈')),
        ),
      ),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => SurveyPage(
          historyStore: historyStore,
          guideService: ReadinessGuideService(
            client: GeminiGuideClient(apiKey: ''),
          ),
          dogsApi: dogsApi,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();
    for (var section = 0; section < scenarioSections.length; section++) {
      for (
        var index = 0;
        index < scenarioSections[section].questions.length;
        index++
      ) {
        final question = scenarioSections[section].questions[index];
        await tester.tap(find.byKey(Key('scenario_${question.id}_option_0')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('surveyNextButton')));
        await tester.pumpAndSettle();
      }
    }

    expect(find.text('준비도 결과'), findsOneWidget);
    expect(find.text('엔진 안내'), findsOneWidget);
    final savedMessage = find.text('자가점검 결과를 마이페이지 기록에 저장했습니다.');
    await tester.scrollUntilVisible(
      savedMessage,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(savedMessage, findsOneWidget);
    expect(find.text('이 안내는 입양 허가나 거부가 아닙니다.'), findsOneWidget);
    final records = await historyStore.load(auth.session!.user!.id);
    expect(records, hasLength(1));

    final breedButton = find.text('생활에 맞는 견종 찾아보기');
    await tester.scrollUntilVisible(
      breedButton,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(breedButton);
    await tester.pumpAndSettle();
    expect(find.text('견종 추천'), findsOneWidget);
    expect(find.text('견종 검색'), findsOneWidget);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('홈으로'));
    await tester.pumpAndSettle();
    expect(find.text('테스트 홈'), findsOneWidget);
  });
}
