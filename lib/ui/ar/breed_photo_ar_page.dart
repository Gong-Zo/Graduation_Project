/// 견종 추천 사진을 비추면 소개가 나오는 AR 화면. 웹 카메라 + QR/사진 지문.
import 'package:flutter/material.dart';

import '../../data/breed_ar_target.dart';
import '../shared/network_dog_photo.dart';
import 'breed_ar_camera_stub.dart'
    if (dart.library.js_interop) 'breed_ar_camera_web.dart';
import 'breed_live_ar_page.dart';

class BreedPhotoArPage extends StatefulWidget {
  const BreedPhotoArPage({super.key, required this.targets});

  final List<BreedArTarget> targets;

  @override
  State<BreedPhotoArPage> createState() => _BreedPhotoArPageState();
}

class _BreedPhotoArPageState extends State<BreedPhotoArPage> {
  String? _foundId;
  String _message = '';

  BreedArTarget? get _found {
    final id = _foundId;
    if (id == null) return null;
    for (final target in widget.targets) {
      if (target.englishName == id) return target;
    }
    return null;
  }

  void _onEvent(String type, String? id) {
    if (!mounted) return;
    setState(() {
      if (type == 'found') {
        _foundId = id;
        _message = '';
      } else if (type == 'lost') {
        _foundId = null;
        _message = '입간판처럼 추천 사진(QR 포함)을 다시 담아 주세요.';
      } else if (type == 'scanning') {
        _message = '추천 화면의 견종 사진을 비춰 주세요.';
      } else if (type == 'preparing') {
        _message = '카메라를 준비하고 있어요.';
      } else if (type == 'error') {
        _message = _errorMessage(id);
      }
    });
  }

  String _errorMessage(String? code) {
    return switch (code) {
      'NotAllowedError' || 'PermissionDeniedError' =>
        '카메라 권한을 허용한 뒤 다시 열어 주세요.',
      'NotFoundError' => '카메라가 있는 휴대폰에서 열어 주세요.',
      'NotReadableError' => '다른 앱이 카메라를 쓰는 중인지 확인해 주세요.',
      'NoTargets' => '비출 추천 사진이 없습니다.',
      _ => '카메라를 켜지 못했어요. HTTPS 주소와 권한을 확인해 주세요.',
    };
  }

  void _preview(BreedArTarget target) {
    setState(() {
      _foundId = target.englishName;
      _message = '이 기기에서 미리 본 소개입니다. 휴대폰으로 사진을 비추면 같은 말이 나와요.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final found = _found;
    return Scaffold(
      backgroundColor: const Color(0xFF11181C),
      appBar: AppBar(
        title: const Text('사진에 비춰 설명 듣기'),
        backgroundColor: const Color(0xFF11181C),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '추천에 뜬 사진을 다른 화면이나 출력물에 두고 비추면 됩니다. 같은 폰 화면은 카메라가 못 봅니다. '
              '모서리 QR이 함께 보이면 더 잘 찾습니다. 자기 폰을 찍기 어려우면 카메라로 만나기를 쓰세요.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFFD5E4EE),
                height: 1.4,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('openLiveArFromPhoto'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BreedLiveArPage(
                        targets: widget.targets,
                        initialId: _foundId ?? '',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.videocam_outlined, color: Colors.white),
                label: const Text(
                  '카메라로 만나기',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BreedArCameraHost(
                targets: widget.targets,
                onEvent: _onEvent,
              ),
            ),
          ),
          if (_message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                _message,
                style: const TextStyle(color: Color(0xFFEAF5FB)),
              ),
            ),
          if (found != null)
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
                    found.displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF3B82A8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    found.tagline,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF5F7787),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(found.introText, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          SizedBox(
            height: 88,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              scrollDirection: Axis.horizontal,
              itemCount: widget.targets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final target = widget.targets[index];
                return InkWell(
                  key: Key('arPreview-${target.englishName}'),
                  onTap: () => _preview(target),
                  child: SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NetworkDogPhoto(
                          url: target.photoUrls.first,
                          width: 48,
                          height: 48,
                          borderRadius: 8,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          target.spokenName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
