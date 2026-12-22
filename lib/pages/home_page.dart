import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/process_record.dart';
import '../repositories/history_repository.dart';

/// 页面层 · 首页：选择相册视频、查看最近处理记录。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _history = HistoryRepository();
  final _picker = ImagePicker();
  List<ProcessRecord> _records = [];
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  Future<void> _refreshHistory() async {
    final records = await _history.load();
    if (!mounted) return;
    setState(() => _records = records);
  }

  /// 打开系统相册选视频，成功后进入编辑预览页。
  Future<void> _pickVideo() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file == null || !mounted) return; // 用户取消
      await Navigator.pushNamed<void>(
        context,
        '/editor',
        arguments: EditorArgs(sourcePath: file.path),
      );
      await _refreshHistory();
    } catch (_) {
      if (mounted) _showMessage('读取视频失败，请重试');
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _formatTime(DateTime time) {
    final m = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    final h = time.hour.toString().padLeft(2, '0');
    final min = time.minute.toString().padLeft(2, '0');
    return '$m-$d $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('视频去水印',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 合规使用提示（常驻）
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFE1A8)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: Color(0xFFB7791F)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '仅处理自己创作或已获授权的视频，请尊重原作者版权与平台规则。',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFF8A5A00), height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Icon(Icons.video_library_outlined,
                size: 56, color: Color(0xFF161823)),
            const SizedBox(height: 16),
            const Text('把视频里的水印去掉',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              '从相册选一段已保存的视频，框选水印位置，\n'
              '选「智能修补」或「裁剪」处理，再存回相册。\n'
              '全程在手机本地完成，不联网、不上传。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.7),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _isPicking ? null : _pickVideo,
                icon: _isPicking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.photo_library_outlined),
                label: Text(_isPicking ? '正在打开相册...' : '从相册选择视频'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF161823),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('最近处理',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                if (_records.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await _history.clear();
                      await _refreshHistory();
                    },
                    child: const Text('清空', style: TextStyle(fontSize: 13)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('还没有处理记录',
                      style: TextStyle(fontSize: 13, color: Colors.grey)),
                ),
              )
            else
              ..._records.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFF0F1F5),
                        child: Icon(Icons.movie_outlined,
                            color: Color(0xFF161823)),
                      ),
                      title: Text(item.sourceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14)),
                      subtitle: Text(
                          '${item.mode.label} · ${_formatTime(item.createdAt)}',
                          style: const TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: () => Navigator.pushNamed<void>(
                        context,
                        '/result',
                        arguments: ResultArgs(
                          outputPath: item.outputPath,
                          sourceName: item.sourceName,
                          mode: item.mode,
                        ),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
