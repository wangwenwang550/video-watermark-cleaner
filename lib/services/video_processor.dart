import 'dart:ui';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import '../models/process_record.dart';

/// 水印框位置，用 0~1 的相对比例表示，方便适配不同尺寸的视频画面。
class WatermarkBox {
  const WatermarkBox({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  /// 默认框在右下角（抖音水印常见位置）
  factory WatermarkBox.defaultBottomRight() => const WatermarkBox(
        left: 0.62,
        top: 0.76,
        width: 0.34,
        height: 0.18,
      );

  final double left;
  final double top;
  final double width;
  final double height;

  WatermarkBox copyWith({
    double? left,
    double? top,
    double? width,
    double? height,
  }) {
    return WatermarkBox(
      left: left ?? this.left,
      top: top ?? this.top,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }
}

/// 业务逻辑层：调用本地 FFmpeg 处理视频，完全离线，不联网、不上传。
class VideoProcessor {
  /// 处理视频并返回输出文件路径。
  ///
  /// - [mode = delogo]：用周围像素插值填补水印，画面尺寸完整保留（默认）
  /// - [mode = crop]：裁掉含水印的一整条边（在「裁底部」与「裁右侧」中自动选损失更小的）
  Future<String> process({
    required String inputPath,
    required String outputPath,
    required WatermarkBox box,
    required ProcessMode mode,
    required Size videoSize,
  }) async {
    final w = videoSize.width.floor();
    final h = videoSize.height.floor();
    if (w < 2 || h < 2) {
      throw const ProcessException('无法读取视频尺寸，请换一个视频重试');
    }

    final filter = mode == ProcessMode.crop
        ? _buildCropFilter(box, w, h)
        : _buildDelogoFilter(box, w, h);

    final command = [
      '-y',
      '-i',
      '"$inputPath"',
      '-filter_complex',
      '"$filter"',
      '-map',
      '[out]',
      '-map',
      '0:a?',
      '-c:v',
      'libx264',
      '-preset',
      'veryfast',
      '-crf',
      '23',
      '-c:a',
      'copy',
      '-movflags',
      '+faststart',
      '"$outputPath"',
    ].join(' ');

    final session = await FFmpegKit.execute(command);
    final code = await session.getReturnCode();
    if (!ReturnCode.isSuccess(code)) {
      final output = await session.getOutput() ?? '';
      final tail = output.trim().split('\n').reversed.take(3).join(' ');
      throw ProcessException('视频处理失败${tail.isEmpty ? '' : '：$tail'}');
    }
    return outputPath;
  }

  /// 裁剪：比较「裁掉底部」和「裁掉右侧」各保留多少画面，选保留更多的一种。
  String _buildCropFilter(WatermarkBox box, int w, int h) {
    final bx = _even((box.left * w).floor(), max: w - 2);
    final by = _even((box.top * h).floor(), max: h - 2);

    final keepByBottom = by / h; // 裁底部后保留的高度比例
    final keepByRight = bx / w; // 裁右侧后保留的宽度比例

    final cropW = keepByBottom >= keepByRight ? _even(w) : _even(bx, max: w - 2);
    final cropH = keepByBottom >= keepByRight ? _even(by, max: h - 2) : _even(h);
    return 'crop=$cropW:$cropH:0:0[out]';
  }

  /// 智能修补：delogo 用框四周的像素插值填补水印，保留完整画面尺寸。
  /// 注意：delogo 需要框外至少留 2 像素边界用于取样，所以坐标做了内缩。
  String _buildDelogoFilter(WatermarkBox box, int w, int h) {
    final bx = _even((box.left * w).floor(), min: 2, max: w - 10);
    final by = _even((box.top * h).floor(), min: 2, max: h - 10);
    final bw = _even((box.width * w).floor(), min: 4, max: w - bx - 2);
    final bh = _even((box.height * h).floor(), min: 4, max: h - by - 2);
    return 'delogo=x=$bx:y=$by:w=$bw:h=$bh:show=0[out]';
  }

  /// 视频编码要求宽高为偶数，这里统一向下取偶数。
  int _even(int value, {int min = 2, int? max}) {
    var v = value ~/ 2 * 2;
    if (v < min) v = min ~/ 2 * 2;
    if (max != null && v > max) v = max ~/ 2 * 2;
    return v < 2 ? 2 : v;
  }
}

class ProcessException implements Exception {
  const ProcessException(this.message);
  final String message;

  @override
  String toString() => message;
}
