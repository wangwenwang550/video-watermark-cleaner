import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// 本地存储层：把处理好的本地视频写入 Android 系统相册。
/// 复用 MainActivity.kt 的 MethodChannel，不联网、不上传。
class MediaSaver {
  static const MethodChannel _channel =
      MethodChannel('com.example.douyin_watermark_cleaner/media_saver');

  Future<void> saveLocalVideo(String filePath) async {
    // Android 10+ 通过 MediaStore 保存，无需存储权限；Android 9 及以下需动态申请。
    final needsPermission =
        await _channel.invokeMethod<bool>('needsStoragePermission') ?? false;
    if (needsPermission) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw const SaveException('需要存储权限才能把视频保存到相册');
      }
    }

    final name = 'video_clean_${DateTime.now().millisecondsSinceEpoch}.mp4';
    try {
      final saved = await _channel.invokeMethod<bool>('saveVideoFile', {
            'filePath': filePath,
            'displayName': name,
          }) ??
          false;
      if (!saved) {
        throw const SaveException('保存到相册失败，请重试');
      }
    } on SaveException {
      rethrow;
    } catch (_) {
      throw const SaveException('保存过程发生错误，请重试');
    }
  }
}

class SaveException implements Exception {
  const SaveException(this.message);
  final String message;

  @override
  String toString() => message;
}
