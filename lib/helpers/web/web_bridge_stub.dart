import 'dart:typed_data';

class WebBridge {
  static bool open(String url, {bool newTab = true}) => false;
  static Future<bool> share(String text) async => false;
  static bool download(List<int> bytes, String name, String mime) => false;
  static Future<Map<String, dynamic>?> location() async => null;
  static Future<({String name, Uint8List bytes})?> pickFile(
          String accept) async =>
      null;
  static Future<bool> recStart(int maxSeconds) async => false;
  static ({double level, bool running}) recLevel() =>
      (level: 0.0, running: false);
  static Future<({Uint8List wav, int ms})?> recStop(bool cancel) async => null;
  static void playAudio(String url) {}
  static Future<String> ocr(String imageUrl, String lang) async => '';
}
