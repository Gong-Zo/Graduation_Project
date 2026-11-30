import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/ui/shared/home_action_button.dart';

void main() {
  testWidgets('자가진단 홈 이동은 취소할 수 있고 확인하면 홈으로 간다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        actions: const [
                          HomeActionButton(confirmBeforeLeaving: true),
                        ],
                      ),
                      body: const Text('자가진단'),
                    ),
                  ),
                ),
                child: const Text('자가진단 열기'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('자가진단 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    expect(find.text('저장하지 않고 나가겠습니까?'), findsOneWidget);

    await tester.tap(find.text('아니요'));
    await tester.pumpAndSettle();
    expect(find.text('자가진단'), findsOneWidget);

    await tester.tap(find.byKey(const Key('homeActionButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('네'));
    await tester.pumpAndSettle();
    expect(find.text('자가진단 열기'), findsOneWidget);
    expect(find.text('자가진단'), findsNothing);
  });
}
