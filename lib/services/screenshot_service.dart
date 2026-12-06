import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';

class ScreenshotService {
  static final GlobalKey boundaryKey = GlobalKey();
  static String _currentScreen = 'screen';
  static String _currentLocale = 'tr';

  static void configure({required String screen, required String locale}) {
    _currentScreen = screen;
    _currentLocale = locale;
  }

  static Future<String> get basePath async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/screenshots';
    final directory = Directory(path);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return path;
  }

  static Future<String> capture(String name) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return '';

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return '';

      final base = await basePath;
      final localeDir = Directory('$base/$_currentLocale');
      if (!await localeDir.exists()) await localeDir.create(recursive: true);

      final file = File('${localeDir.path}/${_currentScreen}_$name.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      return file.path;
    } catch (e) {
      debugPrint('Screenshot error: $e');
      return '';
    }
  }

  static Future<List<File>> getScreenshots(String locale) async {
    final base = await basePath;
    final dir = Directory('$base/$locale');
    if (!await dir.exists()) return [];
    return dir.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList();
  }
}
