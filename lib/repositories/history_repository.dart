import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/process_record.dart';

/// 本地存储层：保存最近 20 条处理记录，只保留输出文件仍存在的条目。
class HistoryRepository {
  static const _key = 'process_history_v1';
  static const _maxItems = 20;

  Future<List<ProcessRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? <String>[];
    final records = raw
        .map((item) =>
            ProcessRecord.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .where((r) => File(r.outputPath).existsSync())
        .toList();
    return records;
  }

  Future<void> add(ProcessRecord record) async {
    final list = await load();
    list.insert(0, record);
    final trimmed = list.take(_maxItems).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      trimmed.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
