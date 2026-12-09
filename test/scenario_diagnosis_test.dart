/// 시나리오 자가진단은 점수를 숨기고 장면·피드백·견종 추천으로 이어 준다.
import 'package:flutter/material.dart';
import 'package:flutter_application_1/diagnosis/guide/gemini_guide_client.dart';
import 'package:flutter_application_1/diagnosis/guide/readiness_guide_service.dart';
import 'package:flutter_application_1/diagnosis/scenario/diagnosis_scenario.dart';
import 'package:flutter_application_1/ui/diagnosis/diagnosis_intro_page.dart';
import 'package:flutter_application_1/ui/diagnosis/scenario_diagnosis_page.dart';
import 'package:flutter_test/flutter_test.dart';

const _twoScenes = [
  weekdayEmptyHomeScene,
  DiagnosisScene(
    id: 'second',
    title: '피곤한 하루의 끝',
    story: '산책을 기다리는 반려견이 있습니다.',
    prompt: '이 장면에서 가장 가까운 쪽은 어느 쪽인가요?',
    section: '경제',
    choices: [
      ScenarioChoice(
        id: 'second_a',
        label: '피곤하더라도 산책을 나간다',
        reflection: '점수는 내지 않으며 입양 허가·거부가 아닙니다.',
      ),
    ],
  ),
];

void main() {
  testWidgets('자가진단 시작 후 장면을 고르면 안내가 뜨고 점수는 없다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: DiagnosisIntroPage()));

    expect(find.text('자가진단 시작하기'), findsOneWidget);
    expect(find.text('시나리오 자가점검'), findsNothing);

    await tester.tap(find.text('자가진단 시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('화요일 저녁, 빈 집'), findsOneWidget);
    expect(find.textContaining('점수를 매기지 않습니다'), findsOneWidget);
    expect(find.textContaining('입양 허가나 거부'), findsNothing);
    expect(find.text('생활'), findsOneWidget);
    expect(find.text('경제'), findsOneWidget);
    expect(find.text('돌봄 책임'), findsOneWidget);

    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsOneWidget);
    await tester.tap(find.text('아니요'));
    await tester.pumpAndSettle();
    expect(find.text('화요일 저녁, 빈 집'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scenarioChoice_workday_long')));
    await tester.pumpAndSettle();

    expect(find.text('이 장면에서 생각해 볼 점'), findsOneWidget);
    expect(find.textContaining('입양 허가나 거부가 아닙니다'), findsOneWidget);
    expect(find.textContaining('종합'), findsNothing);
    expect(find.text('숫자로 보려면 자가점검'), findsNothing);
    expect(find.byKey(const Key('scenarioNextButton')), findsOneWidget);
  });

  testWidgets('고른 뒤 다음을 누르면 다음 장면으로 간다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: ScenarioDiagnosisPage(
          scenes: _twoScenes,
          guideService: ReadinessGuideService(
            client: GeminiGuideClient(apiKey: ''),
          ),
        ),
      ),
    );

    expect(find.text('장면 1 / 2'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('scenarioNextButton')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const Key('scenarioChoice_workday_long')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scenarioNextButton')));
    await tester.pumpAndSettle();

    expect(find.text('피곤한 하루의 끝'), findsOneWidget);
    expect(find.text('장면 2 / 2'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('경제')).style?.fontWeight,
      FontWeight.bold,
    );
    expect(find.text('진단 마치기'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scenarioChoice_second_a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scenarioNextButton')));
    await tester.pumpAndSettle();

    expect(find.text('진단 피드백'), findsOneWidget);
    expect(find.text('장면을 모두 그려 봤어요'), findsOneWidget);
    expect(find.text('생활에 맞는 견종 찾아보기'), findsOneWidget);
    expect(find.text('종합 점수'), findsNothing);
  });
}
