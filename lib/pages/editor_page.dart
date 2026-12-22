import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import '../models/process_record.dart';
import '../repositories/history_repository.dart';
import '../services/video_processor.dart';

/// 页面层 · 编辑预览页：框选水印区域、选择处理方式、执行本地处理。
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.args});

  final EditorArgs args;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final VideoPlayerController _controller;
  final _processor = VideoProcessor();
  final _history = HistoryRepository();

  WatermarkBox _box = WatermarkBox.defaultBottomRight();
  ProcessMode _mode = ProcessMode.delogo;
  bool _isReady = false;
  bool _isProcessing = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.args.sourcePath))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _isReady = true);
        _controller.play();
      }).catchError((_) {
        if (mounted) setState(() => _errorText = '视频加载失败，请重新选择');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 开始处理：交给 FFmpeg 离线完成，成功后写入历史并跳转到结果页。
  Future<void> _startProcess() async {
    if (_isProcessing || !_isReady) return;
    setState(() {
      _isProcessing = true;
      _errorText = null;
    });

    try {
      final dir = await getTemporaryDirectory();
      final outputPath =
          '${dir.path}/clean_${DateTime.now().millisecondsSinceEpoch}.mp4';
      await _processor.process(
        inputPath: widget.args.sourcePath,
        outputPath: outputPath,
        box: _box,
        mode: _mode,
        videoSize: _controller.value.size,
      );
      await _history.add(ProcessRecord(
        sourceName: widget.args.sourcePath.split(Platform.pathSeparator).last,
        outputPath: outputPath,
        mode: _mode,
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      await Navigator.pushNamed<void>(
        context,
        '/result',
        arguments: ResultArgs(
          outputPath: outputPath,
          sourceName: widget.args.sourcePath.split(Platform.pathSeparator).last,
          mode: _mode,
        ),
      );
    } on ProcessException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } catch (_) {
      if (mounted) setState(() => _errorText = '处理失败，请重试或换一个视频');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('框选水印并处理')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 视频预览 + 可拖动/缩放的水印框
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: _isReady ? _controller.value.aspectRatio : 9 / 16,
                child: Container(
                  color: const Color(0xFF161823),
                  alignment: Alignment.center,
                  child: _isReady
                      ? Stack(
                          children: [
                            VideoPlayer(_controller),
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: () => _controller.value.isPlaying
                                    ? _controller.pause()
                                    : _controller.play(),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                ignoring: false,
                                child: WatermarkSelector(
                                  box: _box,
                                  onChanged: (next) =>
                                      setState(() => _box = next),
                                ),
                              ),
                            ),
                          ],
                        )
                      : _errorText != null
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(_errorText!,
                                  textAlign: TextAlign.center,
                                  style:
                                      const TextStyle(color: Colors.white70)),
                            )
                          : const CircularProgressIndicator(
                              color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text('拖动黄框对准水印，拖右下角圆点可调整大小',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ),
                TextButton(
                  onPressed: () => setState(
                      () => _box = WatermarkBox.defaultBottomRight()),
                  child: const Text('套用右下角', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('处理方式',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _ModeOption(
              mode: ProcessMode.delogo,
              selected: _mode == ProcessMode.delogo,
              description: '用周围像素插值填补水印，画面完整保留；运动背景可能略有涂抹',
              onTap: () => setState(() => _mode = ProcessMode.delogo),
            ),
            const SizedBox(height: 8),
            _ModeOption(
              mode: ProcessMode.crop,
              selected: _mode == ProcessMode.crop,
              description: '裁掉含水印的一边，画面最干净但会少一小块',
              onTap: () => setState(() => _mode = ProcessMode.crop),
            ),
            if (_errorText != null && _isReady) ...[
              const SizedBox(height: 12),
              Text(_errorText!,
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _isProcessing || !_isReady ? null : _startProcess,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF161823),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isProcessing
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          ),
                          SizedBox(width: 10),
                          Text('正在本地处理...'),
                        ],
                      )
                    : const Text('开始处理',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 水印框选覆盖层：拖动框体移动位置，拖动右下角圆点缩放大小。
class WatermarkSelector extends StatelessWidget {
  const WatermarkSelector({
    super.key,
    required this.box,
    required this.onChanged,
  });

  final WatermarkBox box;
  final ValueChanged<WatermarkBox> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final left = box.left * w;
        final top = box.top * h;
        final width = box.width * w;
        final height = box.height * h;

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: width,
              height: height,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (details) {
                  final nextLeft =
                      (box.left + details.delta.dx / w).clamp(0.0, 1.0 - box.width);
                  final nextTop =
                      (box.top + details.delta.dy / h).clamp(0.0, 1.0 - box.height);
                  onChanged(box.copyWith(left: nextLeft, top: nextTop));
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    border: Border.all(color: Colors.amberAccent, width: 2),
                  ),
                  alignment: Alignment.topLeft,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Text('水印区域',
                        style: TextStyle(
                            color: Colors.amberAccent, fontSize: 11)),
                  ),
                ),
              ),
            ),
            // 右下角缩放手柄
            Positioned(
              left: left + width - 14,
              top: top + height - 14,
              width: 28,
              height: 28,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final nextWidth = (box.width + details.delta.dx / w)
                      .clamp(0.10, 1.0 - box.left);
                  final nextHeight = (box.height + details.delta.dy / h)
                      .clamp(0.08, 1.0 - box.top);
                  onChanged(
                      box.copyWith(width: nextWidth, height: nextHeight));
                },
                child: const CircleAvatar(
                  backgroundColor: Colors.amberAccent,
                  child: Icon(Icons.drag_handle, size: 16, color: Colors.black),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.selected,
    required this.description,
    required this.onTap,
  });

  final ProcessMode mode;
  final bool selected;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF161823) : Colors.transparent,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: const Color(0xFF161823),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mode.label,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(description,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
