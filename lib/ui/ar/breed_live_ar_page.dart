/// 버튼 한 번에 전면 카메라를 켜고, 추천 강아지를 화면 안에 보여 준다.
import 'package:flutter/material.dart';

import '../../data/breed_ar_target.dart';
import 'breed_ar_camera_stub.dart'
    if (dart.library.js_interop) 'breed_ar_camera_web.dart';

class BreedLiveArPage extends StatefulWidget {
  const BreedLiveArPage({
    super.key,
    required this.targets,
    this.initialId = '',
  });

  final List<BreedArTarget> targets;
  final String initialId;

  @override
  State<BreedLiveArPage> createState() => _BreedLiveArPageState();
}

class _BreedLiveArPageState extends State<BreedLiveArPage> {
  late String _selectedId;
  String _message = '카메라를 켜면 추천 강아지가 옆에 나타나요.';

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialId.isNotEmpty
        ? widget.initialId
        : (widget.targets.isEmpty ? '' : widget.targets.first.englishName);
  }

  BreedArTarget? get _selected {
    for (final target in widget.targets) {
      if (target.englishName == _selectedId) return target;
    }
    return widget.targets.isEmpty ? null : widget.targets.first;
  }

  void _onEvent(String type, String? id) {
    if (!mounted) return;
    setState(() {
      _message = switch (type) {
        'preparing' => '카메라를 준비하고 있어요.',
        'live' => '얼굴을 비추면 강아지가 옆에 붙어요. 얼굴이 없어도 아래쪽에 보여요.',
        'tracking' => '얼굴을 찾아 강아지를 옆에 두고 있어요.',
        'searching' => '얼굴이 안 보여도 강아지는 화면에 있어요.',
        'error' => _errorMessage(id),
        _ => _message,
      };
    });
  }

  String _errorMessage(String? code) {
    return switch (code) {
      'NotAllowedError' || 'PermissionDeniedError' =>
        '카메라 권한을 허용한 뒤 다시 열어 주세요.',
      'NotFoundError' => '카메라가 있는 휴대폰에서 열어 주세요.',
      'NoTargets' => '만날 추천 견종이 없습니다.',
      _ => '카메라를 켜지 못했어요. 앱 설정에서 카메라 권한을 확인해 주세요.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _selected;
    return Scaffold(
      backgroundColor: const Color(0xFF11181C),
      appBar: AppBar(
        title: const Text('카메라로 만나기'),
        backgroundColor: const Color(0xFF11181C),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '같은 화면을 찍을 필요 없이, 전면 카메라에 추천 강아지가 붙습니다. 영상은 이 기기에서만 처리합니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFFD5E4EE),
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BreedArCameraHost(
                targets: widget.targets,
                onEvent: _onEvent,
                pageSrc: 'ar/breed-live.html',
                channel: 'petbefore-breed-live',
                selectedId: _selectedId,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(
              _message,
              style: const TextStyle(color: Color(0xFFEAF5FB)),
            ),
          ),
          if (selected != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selected.displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF3B82A8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(selected.introText, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              scrollDirection: Axis.horizontal,
              itemCount: widget.targets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final target = widget.targets[index];
                final on = target.englishName == _selectedId;
                return ChoiceChip(
                  key: Key('liveBreed-${target.englishName}'),
                  label: Text(target.spokenName),
                  selected: on,
                  onSelected: (_) => setState(() => _selectedId = target.englishName),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
