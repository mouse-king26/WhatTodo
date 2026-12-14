import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

/// 一次图片读取的结果：转好的 data URL + 读不出来的张数。
/// 失败必须报上来(§5.3)——一张图都读不到时静默当"没这张"，会让表单看起来
/// 解析成功、其实模型只拿到了文字
class ImageBatch {
  const ImageBatch({this.dataUrls = const [], this.failed = 0});

  final List<String> dataUrls;
  final int failed;
}

/// 分享的图片 → OpenAI 兼容的 data URL：最长边缩到 [maxSide]，
/// 控制请求体积与视觉模型的 token 消耗。单张解码失败就跳过并计入
/// [ImageBatch.failed]，不因为一张图拖垮整次分享
Future<ImageBatch> imageDataUrls(
  Iterable<String> paths, {
  int maxSide = 1280,
}) async {
  final out = <String>[];
  var failed = 0;
  for (final path in paths) {
    final url = await _one(path, maxSide);
    if (url == null) {
      failed++;
    } else {
      out.add(url);
    }
  }
  return ImageBatch(dataUrls: out, failed: failed);
}

Future<String?> _one(String path, int maxSide) async {
  final file = File(path);
  if (!await file.exists()) return null;
  try {
    final bytes = await file.readAsBytes();
    var codec = await ui.instantiateImageCodec(bytes);
    var image = (await codec.getNextFrame()).image;
    final longest = math.max(image.width, image.height);
    if (longest > maxSide) {
      final scale = maxSide / longest;
      codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: (image.width * scale).round(),
        targetHeight: (image.height * scale).round(),
      );
      image = (await codec.getNextFrame()).image;
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
  } catch (_) {
    // 坏图/不支持的格式：计入失败
    return null;
  }
}
