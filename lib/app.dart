import 'package:flutter/material.dart';
import 'models/process_record.dart';
import 'pages/home_page.dart';
import 'pages/editor_page.dart';
import 'pages/result_page.dart';

/// 根组件：统一主题与 3 个页面路由。
/// V1 共 3 个页面：首页、编辑预览页、结果预览页。
class CleanerApp extends StatelessWidget {
  const CleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '视频去水印',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF161823)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7F9),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF161823),
          surfaceTintColor: Colors.white,
          elevation: 0,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomePage(),
        '/editor': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as EditorArgs;
          return EditorPage(args: args);
        },
        '/result': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as ResultArgs;
          return ResultPage(args: args);
        },
      },
    );
  }
}
