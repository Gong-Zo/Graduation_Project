/// 60문항 자가점검. 진단 장면 문항과 섞지 않는다.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/auth/auth_controller.dart';
import 'package:flutter_application_1/auth/auth_models.dart';
import 'package:flutter_application_1/auth/auth_scope.dart';
import 'package:flutter_application_1/auth/auth_service.dart';
import 'package:flutter_application_1/auth/auth_store.dart';
import 'package:flutter_application_1/data/abandonment_api_client.dart';
import 'package:flutter_application_1/data/dogs_api_client.dart';
import 'package:flutter_application_1/data/open_dog_registry_client.dart';
import 'package:flutter_application_1/diagnosis/guide/gemini_guide_client.dart';
import 'package:flutter_application_1/diagnosis/guide/readiness_guide_service.dart';
import 'package:flutter_application_1/diagnosis/survey/survey_history_store.dart';
import 'package:flutter_application_1/ui/survey_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('시작 안내에서 자가점검 질문으로 이동한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 5000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    expect(find.text('반려견 맞이를 위한\n준비도 자가점검'), findsOneWidget);
    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsNothing);

    await tester.scrollUntilVisible(find.text('자가점검 시작하기'), 300);
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsOneWidget);
    expect(find.text('자가점검 시작하기'), findsNothing);
    expect(find.text('예상치 못한 야근'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, '다음'));
    await tester.pumpAndSettle();

    expect(find.text('1. 반려견의 기본 양육비를 꾸준히 감당할 수 있나요?'), findsOneWidget);
    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, '이전'));
    await tester.pumpAndSettle();

    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '다음'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '다음'));
    await tester.pumpAndSettle();

    expect(find.text('10. 이사하거나 취업한 뒤에도 계속 돌볼 계획인가요?'), findsOneWidget);
    expect(find.text('11. 가까운 응급 동물병원의 위치를 알고 있나요?'), findsOneWidget);
  });

  testWidgets('숫자 키로 보기를 고르고 Enter로 다음 영역으로 간다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 5000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    await tester.scrollUntilVisible(find.text('자가점검 시작하기'), 300);
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsOneWidget);
    expect(find.text('4~5시간'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();

    expect(find.text('1시간 미만'), findsOneWidget);
    expect(find.text('4~5시간'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('1. 반려견의 기본 양육비를 꾸준히 감당할 수 있나요?'), findsOneWidget);
    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsNothing);
  });

  testWidgets('좁은 화면에서도 시각 선택칸이 오버플로되지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    await tester.ensureVisible(find.text('자가점검 시작하기'));
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('고정 탐색 버튼과 드롭다운 선택이 화면에서 바로 동작한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    await tester.ensureVisible(find.text('자가점검 시작하기'));
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();

    final nextButton = find.widgetWithText(FilledButton, '다음');
    expect(nextButton, findsOneWidget);
    expect(tester.getRect(nextButton).bottom, lessThan(900));

    await tester.tap(find.text('4~5시간'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5시간 이상').last);
    await tester.pumpAndSettle();
    expect(find.text('5시간 이상'), findsOneWidget);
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
              child: const Text('자가점검 열기'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('자가점검 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsNothing);
    expect(find.text('자가점검 열기'), findsOneWidget);
  });

  testWidgets('문항을 시작한 뒤에는 홈으로 나가기 전에 확인한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SurveyPage()));

    await tester.scrollUntilVisible(find.text('자가점검 시작하기'), 300);
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsOneWidget);

    await tester.tap(find.text('아니요'));
    await tester.pumpAndSettle();
    expect(find.text('1. 평일에는 반려견을 혼자 몇 시간 두게 되나요?'), findsOneWidget);
  });

  testWidgets('결과에서 종합 점수를 보고 견종 추천으로 간다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 8000));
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
          registry: OpenDogRegistryClient(
            client: MockClient(
              (_) async => http.Response(
                jsonEncode({'status': 'success', 'data': []}),
                200,
              ),
            ),
          ),
          abandonmentApi: AbandonmentApiClient(serviceKey: ''),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('자가점검 시작하기'), 300);
    await tester.tap(find.text('자가점검 시작하기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, '다음'),
      400,
    );
    await tester.tap(find.widgetWithText(FilledButton, '다음'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, '다음'),
      400,
    );
    await tester.tap(find.widgetWithText(FilledButton, '다음'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, '결과 확인하기'),
      400,
    );
    await tester.tap(find.widgetWithText(FilledButton, '결과 확인하기'));
    await tester.pumpAndSettle();

    expect(find.text('점검 결과'), findsOneWidget);
    expect(find.text('종합 점수'), findsOneWidget);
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
  });
}
