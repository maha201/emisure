import 'package:flutter/services.dart';

class LockController {
  static const MethodChannel _channel = MethodChannel('device.lock');

  static Future<void> unlock() async {
    try {
      await _channel.invokeMethod('stopLockTask');
    } catch (e) {
      print('Error unlocking: $e');
    }
  }
}


class LockService {
  static const MethodChannel _channel = MethodChannel('device.lock');

  static Future<void> enableLock() async {
    await _channel.invokeMethod('startLockTask');
  }

  static Future<void> disableLock() async {
    await _channel.invokeMethod('stopLockTask');
  }
}



class DeviceLockHelper {
  static const platform = MethodChannel('device.lock');

  static Future<void> lock() async {
    try {
      await platform.invokeMethod('startLockTask');
    } on PlatformException catch (e) {
      print('🔒 Lock error: ${e.message}');
    }
  }

  static Future<void> unlock() async {
    try {
      await platform.invokeMethod('stopLockTask');
    } on PlatformException catch (e) {
      print('🔓 Unlock error: ${e.message}');
    }
  }
}

