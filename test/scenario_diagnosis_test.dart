/// 시나리오 자가진단은 점수를 내지 않고 장면·선택·안내만 보여 준다.
import 'package:flutter/material.dart';
import 'package:flutter_application_1/ui/diagnosis/diagnosis_intro_page.dart';
import 'package:flutter_test/flutter_test.dart';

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

    await tester.tap(find.byKey(const Key('scenarioChoice_workday_long')));
    await tester.pumpAndSettle();

    expect(find.text('이 장면에서 생각해 볼 점'), findsOneWidget);
    expect(find.textContaining('입양 허가나 거부가 아닙니다'), findsOneWidget);
    expect(find.textContaining('종합'), findsNothing);
    expect(find.text('숫자로 보려면 자가점검'), findsNothing);
  });
}
