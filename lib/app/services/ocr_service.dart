import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  static TextRecognizer? _recognizer;

  static TextRecognizer get _instance {
    _recognizer ??= TextRecognizer(script: TextRecognitionScript.chinese);
    return _recognizer!;
  }

  static Future<String> recognizeText(File image) async {
    final inputImage = InputImage.fromFile(image);
    final result = await _instance.processImage(inputImage);
    return result.text;
  }

  static void dispose() {
    _recognizer?.close();
    _recognizer = null;
  }
}
