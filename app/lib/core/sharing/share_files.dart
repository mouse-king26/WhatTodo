import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 分享图片的私有副本(§6.1)：`receive_sharing_intent` 交给我们的图在
/// cacheDir 里，系统清缓存/App 更新就没了，而 `pending_shares` 只存路径。
/// 收到分享后立刻把图搬进 App 私有目录，解析与重启恢复都读这份副本；
/// 这份分享处理完(落库/跳过/丢弃)连目录一起删
class ShareFiles {
  ShareFiles(this.root);

  /// 存放所有分享图片的根目录，子目录名 = pending_shares.id
  final Directory root;

  static Future<ShareFiles> open() async {
    final base = await getApplicationSupportDirectory();
    return ShareFiles(Directory('${base.path}/shares'));
  }

  /// 把 [paths] 搬进 `root/<shareId>/`，返回**与输入等长同序**的列表：
  /// 搬成功的换成私有路径，搬不动的保留原路径。长度不变是为了让「本来给了
  /// 几张图」这一信息跟着 pending 行活下去，读取失败由解析那边统计
  Future<List<String>> adopt(String shareId, List<String> paths) async {
    if (paths.isEmpty) return const [];
    final dir = Directory('${root.path}/$shareId');
    final out = <String>[];
    for (var i = 0; i < paths.length; i++) {
      final src = File(paths[i]);
      if (!await src.exists()) {
        out.add(paths[i]);
        continue;
      }
      try {
        await dir.create(recursive: true);
        final dst = await src.rename('${dir.path}/$i${_ext(paths[i])}');
        out.add(dst.path);
      } catch (_) {
        // 跨卷或权限问题：留着原路径，解析侧会计入读取失败
        out.add(paths[i]);
      }
    }
    return out;
  }

  Future<void> purge(String shareId) async {
    try {
      await Directory('${root.path}/$shareId').delete(recursive: true);
    } catch (_) {
      // 本来就没有：无事可做
    }
  }

  /// 库里已经没这行分享的目录(处理完没删成功的残留)：启动时清掉
  Future<void> purgeOrphans(Set<String> liveIds) async {
    if (!await root.exists()) return;
    await for (final e in root.list()) {
      if (e is! Directory) continue;
      final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (liveIds.contains(name)) continue;
      try {
        await e.delete(recursive: true);
      } catch (_) {
        // 删不掉的留给下一轮
      }
    }
  }

  static String _ext(String path) {
    final i = path.lastIndexOf('.');
    if (i <= 0 || i < path.lastIndexOf(Platform.pathSeparator)) return '';
    return path.substring(i);
  }
}
