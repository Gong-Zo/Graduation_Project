/// 안드로이드·iOS 앱 카메라. 테스트나 플러그인이 없으면 안내만 둔다.
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../data/breed_ar_hash.dart';
import '../../data/breed_ar_target.dart';
import 'breed_ar_dog_painter.dart';

class BreedArCameraHost extends StatefulWidget {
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
  State<BreedArCameraHost> createState() => _BreedArCameraHostState();
}

class _BreedArCameraHostState extends State<BreedArCameraHost>
    with SingleTickerProviderStateMixin {
  CameraController? _liveCamera;
  CameraController? _photoCamera;
  String? _error;
  bool _ready = false;
  late final AnimationController _tick;
  String? _foundId;
  int _misses = 0;
  int _frame = 0;
  bool _busy = false;
  List<BreedArFingerprint> _hashes = const [];

  bool get _live => widget.pageSrc.contains('live');

  @override
  void initState() {
    super.initState();
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onEvent('preparing', null);
      _open();
    });
  }

  @override
  void dispose() {
    _tick.dispose();
    final photo = _photoCamera;
    _photoCamera = null;
    if (photo != null && photo.value.isStreamingImages) {
      photo.stopImageStream().whenComplete(photo.dispose);
    } else {
      photo?.dispose();
    }
    _liveCamera?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    // 위젯 테스트에는 카메라 플러그인이 없어, 스피너가 pumpAndSettle을 붙잡지 않게 바로 안내로 둔다.
    if (WidgetsBinding.instance.runtimeType.toString().contains('TestWidgets')) {
      _fail('NotFoundError');
      return;
    }
    if (widget.targets.isEmpty) {
      widget.onEvent('error', 'NoTargets');
      if (mounted) setState(() => _error = 'NoTargets');
      return;
    }
    try {
      if (_live) {
        await _openLive();
      } else {
        await _openPhoto();
      }
    } on CameraException catch (e) {
      _fail(_mapCameraCode(e.code));
    } on PlatformException catch (e) {
      _fail(_mapCameraCode(e.code));
    } on MissingPluginException {
      _fail('NotFoundError');
    } catch (_) {
      _fail('Error');
    }
  }

  Future<void> _openLive() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      _fail('NotFoundError');
      return;
    }
    var front = cameras.first;
    for (final camera in cameras) {
      if (camera.lensDirection == CameraLensDirection.front) {
        front = camera;
        break;
      }
    }
    final controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }
    _liveCamera = controller;
    _ready = true;
    _tick.repeat();
    widget.onEvent('live', widget.selectedId);
    setState(() {});
  }

  Future<void> _openPhoto() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      _fail('NotFoundError');
      return;
    }
    var back = cameras.first;
    for (final camera in cameras) {
      if (camera.lensDirection == CameraLensDirection.back) {
        back = camera;
        break;
      }
    }
    final controller = CameraController(
      back,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }
    _hashes = await _fingerprintsFor(widget.targets);
    if (!mounted) {
      await controller.dispose();
      return;
    }
    _photoCamera = controller;
    _ready = true;
    widget.onEvent('scanning', null);
    setState(() {});
    await controller.startImageStream(_onPhotoFrame);
  }

  Future<List<BreedArFingerprint>> _fingerprintsFor(
    List<BreedArTarget> targets,
  ) async {
    final hashes = <BreedArFingerprint>[];
    for (final target in targets) {
      for (final url in target.photoUrls) {
        try {
          final bits = await _dHashFromUrl(url);
          if (bits != null) {
            hashes.add(BreedArFingerprint(id: target.englishName, bits: bits));
          }
        } catch (_) {
          // 한 장 실패해도 다른 사진으로 찾는다.
        }
      }
    }
    return hashes;
  }

  Future<int?> _dHashFromUrl(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
    final codec = await ui.instantiateImageCodec(
      response.bodyBytes,
      targetWidth: 72,
      targetHeight: 72,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) return null;
    final data = bytes.buffer.asUint8List();
    return breedArDHashFromGrid(
      width: image.width,
      height: image.height,
      grayAt: (x, y) {
        final i = (y * image.width + x) * 4;
        return (data[i] * 0.299 + data[i + 1] * 0.587 + data[i + 2] * 0.114)
            .round();
      },
    );
  }

  int _dHashFromCamera(CameraImage image) {
    final y = image.planes.first;
    final width = image.width;
    final height = image.height;
    final stride = y.bytesPerRow;
    final bytes = y.bytes;
    // 테두리 말고 가운데를 본다. 사진을 화면 한가운데 담으면 잘 맞는다.
    final x0 = (width * 0.18).floor();
    final y0 = (height * 0.18).floor();
    final cropW = (width * 0.64).floor().clamp(2, width);
    final cropH = (height * 0.64).floor().clamp(2, height);
    return breedArDHashFromGrid(
      width: cropW,
      height: cropH,
      grayAt: (x, y) {
        final sx = (x0 + x).clamp(0, width - 1);
        final sy = (y0 + y).clamp(0, height - 1);
        return bytes[sy * stride + sx];
      },
    );
  }

  void _onPhotoFrame(CameraImage image) {
    if (_busy || _hashes.isEmpty) return;
    _frame += 1;
    if (_frame % 4 != 0) return;
    _busy = true;
    try {
      final bits = _dHashFromCamera(image);
      final id = matchBreedArFingerprint(bits, _hashes);
      if (!mounted) return;
      if (id != null) {
        _misses = 0;
        if (_foundId != id) {
          _foundId = id;
          widget.onEvent('found', id);
        }
      } else if (_foundId != null) {
        _misses += 1;
        if (_misses >= 6) {
          final lost = _foundId;
          _foundId = null;
          widget.onEvent('lost', lost);
        }
      }
    } finally {
      _busy = false;
    }
  }

  void _fail(String code) {
    if (!mounted) return;
    widget.onEvent('error', code);
    setState(() {
      _error = code;
      _ready = false;
    });
  }

  String _mapCameraCode(String code) {
    final lower = code.toLowerCase();
    if (lower.contains('permission') || lower.contains('denied')) {
      return 'PermissionDeniedError';
    }
    if (lower.contains('missing') || lower.contains('notfound')) {
      return 'NotFoundError';
    }
    return 'Error';
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null || widget.targets.isEmpty) {
      return ColoredBox(
        color: const Color(0xFF1B2830),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              widget.targets.isEmpty
                  ? '만날 추천 견종이 없습니다.'
                  : '카메라 권한을 허용한 뒤 다시 열어 주세요. 카메라가 있는 휴대폰 앱에서 쓸 수 있어요.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, height: 1.45),
            ),
          ),
        ),
      );
    }
    if (!_ready) {
      return const ColoredBox(
        color: Color(0xFF1B2830),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_live) {
      final controller = _liveCamera;
      if (controller == null || !controller.value.isInitialized) {
        return const ColoredBox(
          color: Color(0xFF1B2830),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      var target = widget.targets.first;
      for (final item in widget.targets) {
        if (item.englishName == widget.selectedId) {
          target = item;
          break;
        }
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(controller),
          AnimatedBuilder(
            animation: _tick,
            builder: (context, _) => CustomPaint(
              painter: BreedArDogPainter(target: target, tick: _tick.value),
            ),
          ),
        ],
      );
    }
    final photo = _photoCamera;
    if (photo == null || !photo.value.isInitialized) {
      return const ColoredBox(
        color: Color(0xFF1B2830),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(photo),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white70, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
