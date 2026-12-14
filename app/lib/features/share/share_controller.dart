import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/database.dart';
import '../../core/sharing/image_payload.dart';
import '../../core/sharing/share_files.dart';
import '../../core/sharing/share_intake.dart';
import '../../domain/share/share_parse.dart';

/// 分享表单的结局：主页据此给一条轻提示，落库本身由表单完成
enum ShareOutcome {
  /// 建成了任务
  task,

  /// 建成了日程（带实例）
  schedule,

  /// 解析失败 → 只存原文的任务，等用户编辑后重新解析
  unparsed,

  /// 用户丢弃
  discarded,

  /// 这份分享上次已经落过库(只是没来得及删 pending 行)：什么都没建
  duplicate,
}

/// 分享进来的图全都没读出来、又没文字：没有任何东西可以交给模型，
/// 直接当解析失败处理(重试入口)，不请求 LLM 瞎编一份
bool shareImagesLost({
  required int total,
  required int readable,
  required String text,
}) =>
    total > 0 && readable == 0 && text.trim().isEmpty;

/// 一份待处理的分享。解析状态也在这里：表单只订阅，不自己调 LLM，
/// 于是"谁在什么时候改了解析结果"只有一处
class ShareRequest {
  const ShareRequest({
    required this.id,
    required this.rawText,
    required this.imagePaths,
    this.parsed,
    this.parsing = false,
    this.failed = false,
    this.failedByImages = false,
    this.imageUnreadable = 0,
  });

  final String id;
  final String rawText;
  final List<String> imagePaths;

  /// 解析结果；null = 还没成功(解析中或失败)
  final ShareParseResult? parsed;

  /// 正在调 LLM
  final bool parsing;

  /// 解析失败(表单里红横幅重试)
  final bool failed;

  /// 失败原因是图片全读不出来(而非模型不可用)：横幅文案与「去设置」跟着变
  final bool failedByImages;

  /// 本次解析读不出来的图片张数(全失败/部分失败都算)：表单里一行提示，
  /// 不让「图丢了」静默成「解析成功」
  final int imageUnreadable;

  ShareRequest copyWith({
    ShareParseResult? parsed,
    bool? parsing,
    bool? failed,
    bool? failedByImages,
    int? imageUnreadable,
  }) =>
      ShareRequest(
        id: id,
        rawText: rawText,
        imagePaths: imagePaths,
        parsed: parsed ?? this.parsed,
        parsing: parsing ?? this.parsing,
        failed: failed ?? this.failed,
        failedByImages: failedByImages ?? this.failedByImages,
        imageUnreadable: imageUnreadable ?? this.imageUnreadable,
      );
}

class ShareState {
  const ShareState({this.requests = const []});

  final List<ShareRequest> requests;

  ShareRequest? get head => requests.isEmpty ? null : requests.first;

  ShareRequest? byId(String id) {
    for (final r in requests) {
      if (r.id == id) return r;
    }
    return null;
  }
}

/// 分享闭环（§10）唯一的状态源：接收 → 落盘 pending_shares → 解析 →
/// 打开快捷表单 → 表单落库/丢弃 → 删行。
/// 被杀恢复：启动时 pending_shares 里还有行就重新解析、重新打开表单
class ShareNotifier extends Notifier<ShareState> {
  ShareIntake? _intake;
  Future<ShareFiles>? _files;
  bool _started = false;

  Future<ShareFiles> _shareFiles() => _files ??= ShareFiles.open();

  @override
  ShareState build() {
    ref.onDispose(() => _intake?.stop());
    return const ShareState();
  }

  /// main 启动一次：先恢复上次未完成的分享，再订阅系统分享
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _restore();
    _intake ??= ShareIntake(_onPayload);
    await _intake!.start();
  }

  Future<void> _restore() async {
    final rows = await ref.read(dbProvider).unfinishedShares();
    debugPrint('[share] restore 未完成=${rows.length} '
        '${rows.map((r) => '${r.id}(parsed=${r.parsed != null})').toList()}');
    // 先清孤儿：行已经处理完、只是删目录没来得及的残留
    try {
      await (await _shareFiles()).purgeOrphans({for (final r in rows) r.id});
    } catch (_) {
      // 清不掉不影响本次恢复
    }
    for (final row in rows) {
      final cached = row.parsed == null ? null : ShareParseResult.decode(row.parsed!);
      _add(ShareRequest(
        id: row.id,
        rawText: row.rawText ?? '',
        imagePaths: _decodePaths(row.imagePaths),
        parsed: cached,
        parsing: cached == null,
      ));
      if (cached == null) unawaited(_parse(row.id));
    }
  }

  void _onPayload(SharedPayload payload) {
    unawaited(_enqueue(payload));
  }

  Future<void> _enqueue(SharedPayload payload) async {
    final id = newId();
    // 图片先搬进私有目录：插件给的是 cacheDir 副本，系统清缓存就没了，
    // 而 pending 行只存路径(§6.1)
    List<String> paths = payload.images;
    try {
      paths = await (await _shareFiles()).adopt(id, payload.images);
    } catch (_) {
      // 搬不动就用原路径，解析时按读取失败计
    }
    // 先落盘再解析：中途被杀，下次启动还能接着处理
    await ref.read(dbProvider).insertPendingShare(
          id: id,
          rawText: payload.text,
          imagePaths: paths,
        );
    debugPrint('[share] enqueue id=$id 图=${paths.length} '
        '文字=${(payload.text ?? '').length}字');
    _add(ShareRequest(
      id: id,
      rawText: payload.text ?? '',
      imagePaths: paths,
      parsing: true,
    ));
    await _parse(id);
  }

  /// 模型访问失败时表单里的「重试」
  Future<void> retry(String id) => _parse(id);

  Future<void> _parse(String id) async {
    final req = state.byId(id);
    if (req == null) return;
    _update(id, (r) => r.copyWith(parsing: true, failed: false));

    final db = ref.read(dbProvider);
    final client = ref.read(llmClientProvider);
    final settings = await ref.read(settingsProvider.future);
    final batch = await imageDataUrls(req.imagePaths);
    final unreadable = batch.failed;
    debugPrint('[share] 解析开始 id=$id 图=${req.imagePaths.length} '
        '读到=${batch.dataUrls.length}');
    // 图全没读出来、又没有文字：没有可解析的内容，走失败(重试)不让模型瞎编
    if (shareImagesLost(
      total: req.imagePaths.length,
      readable: batch.dataUrls.length,
      text: req.rawText,
    )) {
      _update(
        id,
        (r) => r.copyWith(
          parsing: false,
          failed: true,
          failedByImages: true,
          imageUnreadable: unreadable,
        ),
      );
      return;
    }
    ShareParseResult? res;
    if (client != null) {
      final recent = await db.recentTasks(settings.predictExampleCount);
      final spent = await db.spentMinutesOf([for (final t in recent) t.id]);
      res = await parseShare(
        client: client,
        text: req.rawText,
        now: DateTime.now(),
        cacheDays: settings.instanceCacheDays,
        imageDataUrls: batch.dataUrls,
        exemplars: recent,
        spentMinutes: spent,
        customPrompt: settings.parsePrompt,
      );
    }
    if (res == null) {
      debugPrint('[share] 解析失败 id=$id(模型不可用或返回不可用)');
      _update(
        id,
        (r) => r.copyWith(
          parsing: false,
          failed: true,
          failedByImages: false,
          imageUnreadable: unreadable,
        ),
      );
      return;
    }
    debugPrint('[share] 解析完成 id=$id kind=${res.kind} '
        'error=${res.error} warning=${res.warning}');
    await db.setPendingParsed(id, jsonEncode(res.toJson()));
    _update(
      id,
      (r) => r.copyWith(
        parsed: res,
        parsing: false,
        failed: false,
        failedByImages: false,
        imageUnreadable: unreadable,
      ),
    );
  }

  /// 表单已落库/丢弃：删 pending 行、删图片副本并出队
  Future<void> finish(String id) async {
    debugPrint('[share] finish(出队) id=$id');
    await ref.read(dbProvider).deletePendingShare(id);
    try {
      await (await _shareFiles()).purge(id);
    } catch (_) {
      // 删不掉就留着，下次启动按孤儿清
    }
    state = ShareState(requests: [
      for (final r in state.requests)
        if (r.id != id) r,
    ]);
  }

  void _add(ShareRequest req) {
    state = ShareState(requests: [...state.requests, req]);
  }

  void _update(String id, ShareRequest Function(ShareRequest) fn) {
    state = ShareState(requests: [
      for (final r in state.requests) r.id == id ? fn(r) : r,
    ]);
  }

  List<String> _decodePaths(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.whereType<String>().toList();
    } catch (_) {
      // 坏行按没有图片处理
    }
    return const [];
  }
}

final shareProvider =
    NotifierProvider<ShareNotifier, ShareState>(ShareNotifier.new);
