import 'package:flutter/material.dart';
import 'app.dart';

/// 应用入口：只做一件事——启动根组件。
/// 业务代码按「页面层 / 业务逻辑层 / 网络与存储层」拆分在 lib/ 下。
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CleanerApp());
}
