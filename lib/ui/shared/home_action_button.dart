/// 앱바에서 홈으로 돌아가는 버튼. 점검 중이면 저장 없이 나갈지 묻는다.
import 'package:flutter/material.dart';

class HomeActionButton extends StatelessWidget {
  const HomeActionButton({super.key, this.confirmBeforeLeaving = false});

  final bool confirmBeforeLeaving;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('homeActionButton'),
      tooltip: '홈으로',
      onPressed: () => _goHome(context),
      icon: const Icon(Icons.home_rounded),
    );
  }

  Future<void> _goHome(BuildContext context) async {
    if (confirmBeforeLeaving) {
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('저장하지 않고 나가겠습니까?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('아니요'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('네'),
            ),
          ],
        ),
      );
      if (shouldLeave != true || !context.mounted) return;
    }

    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);
  }
}
