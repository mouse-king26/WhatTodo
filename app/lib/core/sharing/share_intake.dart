import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// 一次分享的原始内容：文字 + 图片文件路径。
/// 图片文件本身不落库(仅暂存路径用于重试解析)，视频/文件等其它类型不支持
class SharedPayload {
  const SharedPayload({this.text, this.images = const []});

  final String? text;
  final List<String> images;

  bool get isEmpty => (text == null || text!.trim().isEmpty) && images.isEmpty;
}

/// 系统分享接收(§6.1)：冷启动的 initial media 与运行中的新分享
/// 都转成 [SharedPayload] 交给 [onPayload]；每份分享由上层先落盘再解析
class ShareIntake {
  ShareIntake(this.onPayload);

  final void Function(SharedPayload payload) onPayload;
  StreamSubscription<List<SharedMediaFile>>? _sub;

  Future<void> start() async {
    final initial = await ReceiveSharingIntent.instance.getInitialMedia();
    await _consume(initial);
    _sub = ReceiveSharingIntent.instance.getMediaStream().listen(_consume);
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  Future<void> _consume(List<SharedMediaFile> files) async {
    if (files.isEmpty) return;
    debugPrint('[share] 收到系统分享 ${files.map((f) => '${f.type}:${f.path}').toList()}');
    final texts = <String>[];
    final images = <String>[];
    for (final f in files) {
      final path = f.path.trim();
      if (path.isEmpty) continue;
      switch (f.type) {
        case SharedMediaType.text:
        case SharedMediaType.url:
          texts.add(path);
        case SharedMediaType.image:
          images.add(path);
        case SharedMediaType.video:
        case SharedMediaType.file:
          break;
      }
    }
    // 消费掉同一条 intent：不 reset 的话热重启会把它再交一次
    await ReceiveSharingIntent.instance.reset();
    final payload = SharedPayload(
      text: texts.isEmpty ? null : texts.join('\n'),
      images: images,
    );
    if (payload.isEmpty) return;
    onPayload(payload);
  }
}
