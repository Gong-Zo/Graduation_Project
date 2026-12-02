/// 모바일·테스트. 웹이 아니면 iframe 카메라 대신 안내만 둔다.
import 'package:flutter/material.dart';

import '../../data/breed_ar_target.dart';

class BreedArCameraHost extends StatelessWidget {
  const BreedArCameraHost({
    super.key,
    required this.targets,
    required this.onEvent,
    this.pageSrc = 'ar/breed-photo.html',
    this.channel = 'petbefore-breed-ar',
    this.selectedId = '',
  });

  final List<BreedArTarget> targets;
  final void Function(String type, String? id) onEvent;
  final String pageSrc;
  final String channel;
  final String selectedId;

  @override
  Widget build(BuildContext context) {
    final live = pageSrc.contains('live');
    return ColoredBox(
      key: ObjectKey(onEvent),
      color: const Color(0xFF1B2830),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            targets.isEmpty
                ? '만날 추천 견종이 없습니다.'
                : live
                ? '버튼을 누르면 전면 카메라가 켜지고, 추천 강아지가 화면 안에 나타나요. 휴대폰 브라우저에서 열어 주세요.'
                : '카메라는 웹 브라우저(휴대폰 Chrome)에서 켜집니다. 아래 사진으로 설명을 미리 들을 수 있어요.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, height: 1.45),
          ),
        ),
      ),
    );
  }
}
