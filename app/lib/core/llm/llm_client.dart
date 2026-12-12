import 'dart:convert';

import 'package:dio/dio.dart';

/// OpenAI 兼容协议配置（GLM / DeepSeek / OpenAI 通用）
class LlmConfig {
  const LlmConfig({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
  });
  final String baseUrl;
  final String apiKey;
  final String model;

  bool get isConfigured =>
      baseUrl.isNotEmpty && apiKey.isNotEmpty && model.isNotEmpty;
}

/// 所有 LLM 调用走 [chatJson]：强制 JSON → 提取 → 失败重试 1 次 →
/// 仍失败返回 null，调用方红横幅重试（ARCH §5）
class LlmClient {
  LlmClient(this._config);
  final LlmConfig _config;

  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 40),
    ),
  );

  /// messages 的 content 可以是字符串，也可以是 OpenAI 兼容的多模态数组
  /// （分享截图解析带图片 data URL）
  Future<Map<String, Object?>?> chatJson(
    List<Map<String, Object?>> messages,
  ) async {
    if (!_config.isConfigured) return null;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _dio.post<Map<String, Object?>>(
          '${_config.baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions',
          options: Options(
            headers: {'Authorization': 'Bearer ${_config.apiKey}'},
          ),
          data: {
            'model': _config.model,
            'messages': messages,
            'response_format': {'type': 'json_object'},
            'temperature': 0.2,
          },
        );
        final choices = res.data?['choices'] as List?;
        final content =
            (choices?.first as Map?)?['message']?['content'] as String?;
        final json = extractJson(content);
        if (json != null) return json;
      } on DioException {
        // 网络失败直接重试下一轮；不在这里给用户弹错
      } catch (_) {}
    }
    return null;
  }

  /// 连通性检测（设置页「检测连接」）：一次最小请求、不重试，
  /// 拿到 HTTP 200 就算通（不校验回复内容）
  Future<bool> ping() async {
    if (!_config.isConfigured) return false;
    try {
      final res = await _dio.post<Map<String, Object?>>(
        '${_config.baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions',
        options: Options(
          headers: {'Authorization': 'Bearer ${_config.apiKey}'},
          receiveTimeout: const Duration(seconds: 15),
        ),
        data: {
          'model': _config.model,
          'messages': [
            {'role': 'user', 'content': 'ping'},
          ],
          'max_tokens': 1,
        },
      );
      return (res.statusCode ?? 0) == 200;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

/// 从模型回复里提取 JSON 对象：容忍 ```json 围栏、前后闲话
Map<String, Object?>? extractJson(String? text) {
  if (text == null) return null;
  var s = text.trim();
  final fence = RegExp(
    r'```(?:json)?\s*(.*?)\s*```',
    dotAll: true,
  ).firstMatch(s);
  if (fence != null) s = fence.group(1)!;
  final start = s.indexOf('{');
  final end = s.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    final decoded = jsonDecode(s.substring(start, end + 1));
    if (decoded is Map<String, Object?>) return decoded;
    if (decoded is Map) return decoded.cast<String, Object?>();
  } on FormatException {
    return null;
  }
  return null;
}
