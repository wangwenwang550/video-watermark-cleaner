import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/process_record.dart';
import '../services/media_saver.dart';

/// 页面层 · 结果预览页：先确认处理效果，再手动保存到相册。
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.args});

  final ResultArgs args;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  late final VideoPlayerController _controller;
  bool _isReady = false;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.args.outputPath))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _isReady = true);
        _controller.play();
      }).catchError((_) {
        if (mounted) setState(() => _errorText = '预览加载失败，但仍可尝试保存');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveToGallery() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      await MediaSaver().saveLocalVideo(widget.args.outputPath);
      if (!mounted) return;
      _showMessage('已保存到相册');
      Navigator.popUntil(context, (route) => route.isFirst);
    } on SaveException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } catch (_) {
      if (mounted) setState(() => _errorText = '保存失败，请重试');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('处理效果')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: _isReady ? _controller.value.aspectRatio : 9 / 16,
                child: Container(
                  color: const Color(0xFF161823),
                  alignment: Alignment.center,
                  child: _isReady
                      ? Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            VideoPlayer(_controller),
                            VideoPlayerControls(controller: _controller),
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
            const SizedBox(height: 16),
            Text('处理方式：${widget.args.mode.label}',
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text('原视频：${widget.args.sourceName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            if (_errorText != null && _isReady) ...[
              const SizedBox(height: 12),
              Text(_errorText!,
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _isSaving ? null : _saveToGallery,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF161823),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_isSaving ? '保存中...' : '保存到相册',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isSaving
                  ? null
                  : () => Navigator.pop(context), // 返回上一页重新框选/换处理方式
              child: const Text('重新编辑'),
            ),
            TextButton(
              onPressed: _isSaving
                  ? null
                  : () => Navigator.popUntil(context, (r) => r.isFirst),
              child: const Text('返回首页'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 简单的播放/暂停与进度条控件，避免依赖额外插件。
class VideoPlayerControls extends StatelessWidget {
  const VideoPlayerControls({super.key, required this.controller});

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final position = value.position.inMilliseconds.toDouble();
        final duration = value.duration.inMilliseconds.toDouble();
        return Container(
          color: Colors.black54,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              IconButton(
                icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white),
                onPressed: () =>
                    value.isPlaying ? controller.pause() : controller.play(),
              ),
              Expanded(
                child: Slider(
                  value: duration > 0 ? position.clamp(0, duration) : 0,
                  max: duration > 0 ? duration : 1,
                  onChanged: (v) =>
                      controller.seekTo(Duration(milliseconds: v.toInt())),
                ),
              ),
              Text('${value.position.inSeconds}s',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}
