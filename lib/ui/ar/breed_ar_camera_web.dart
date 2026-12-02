/// 웹에서 입간판처럼 후면 카메라 iframe을 붙인다.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../data/breed_ar_target.dart';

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

class _BreedArCameraHostState extends State<BreedArCameraHost> {
  late final String _viewType;
  web.HTMLIFrameElement? _iframe;
  web.EventListener? _listener;

  @override
  void initState() {
    super.initState();
    _viewType = 'breed-ar-${identityHashCode(this)}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final iframe = web.HTMLIFrameElement()
        ..src = widget.pageSrc
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';
      iframe.setAttribute('allow', "camera *; microphone *");
      iframe.setAttribute('allowfullscreen', 'true');
      _iframe = iframe;
      iframe.onLoad.listen((_) => _sendStart());
      return iframe;
    });
    _listener = _onWindowMessage.toJS;
    web.window.addEventListener('message', _listener!);
  }

  @override
  void didUpdateWidget(covariant BreedArCameraHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targets != widget.targets ||
        oldWidget.selectedId != widget.selectedId) {
      _sendStart();
    }
  }

  @override
  void dispose() {
    _post({'channel': widget.channel, 'type': 'stop'});
    if (_listener != null) {
      web.window.removeEventListener('message', _listener!);
    }
    super.dispose();
  }

  void _onWindowMessage(web.Event event) {
    final message = event as web.MessageEvent;
    if (message.origin != web.window.location.origin) return;
    final data = message.data;
    if (data.isA<JSString>()) {
      _handleJson((data as JSString).toDart);
    }
  }

  void _handleJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      if (decoded['channel'] != widget.channel) return;
      final type = decoded['type'] as String? ?? '';
      if (type == 'ready') {
        _sendStart();
        return;
      }
      widget.onEvent(
        type,
        decoded['id'] as String? ?? decoded['code'] as String?,
      );
    } catch (_) {
      // 다른 iframe 메시지는 무시한다.
    }
  }

  void _sendStart() {
    _post({
      'channel': widget.channel,
      'type': 'start',
      'selectedId': widget.selectedId,
      'targets': [for (final t in widget.targets) t.toJson()],
    });
  }

  void _post(Map<String, Object> payload) {
    final win = _iframe?.contentWindow;
    if (win == null) return;
    win.postMessage(
      jsonEncode(payload).toJS,
      web.window.location.origin.toJS,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
