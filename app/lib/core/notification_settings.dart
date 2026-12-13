import 'package:flutter/services.dart';

const _channel = MethodChannel('whattodo/notify');

/// 跳系统「通知设置」页：用户拒过通知权限后，系统不会再弹授权框，
/// 这里是唯一补救入口（设置页「通知权限」行用）。
Future<void> openNotificationSettings() async {
  try {
    await _channel.invokeMethod<void>('openSettings');
  } on PlatformException {
    // 跳不过去也不影响别的：设置页那一行会继续显示"未开启"
  }
}
