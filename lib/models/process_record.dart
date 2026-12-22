/// 处理方式：智能修补（插值填补水印，保留完整画面）或裁剪画面（裁掉含水印的一边）。
enum ProcessMode {
  delogo('智能修补'),
  crop('裁剪画面');

  const ProcessMode(this.label);
  final String label;
}

/// 跳转编辑页时携带的参数。
class EditorArgs {
  const EditorArgs({required this.sourcePath});

  /// 从相册选中的原视频路径
  final String sourcePath;
}

/// 跳转结果页时携带的参数。
class ResultArgs {
  const ResultArgs({
    required this.outputPath,
    required this.sourceName,
    required this.mode,
  });

  /// 处理后的视频路径（临时目录）
  final String outputPath;
  final String sourceName;
  final ProcessMode mode;
}

/// 一条本地处理记录，存到 SharedPreferences 里方便回看。
class ProcessRecord {
  const ProcessRecord({
    required this.sourceName,
    required this.outputPath,
    required this.mode,
    required this.createdAt,
  });

  final String sourceName;
  final String outputPath;
  final ProcessMode mode;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'sourceName': sourceName,
        'outputPath': outputPath,
        'mode': mode.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProcessRecord.fromJson(Map<String, dynamic> json) => ProcessRecord(
        sourceName: (json['sourceName'] as String?) ?? '未命名视频',
        outputPath: (json['outputPath'] as String?) ?? '',
        mode: ProcessMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => ProcessMode.delogo,
        ),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}
