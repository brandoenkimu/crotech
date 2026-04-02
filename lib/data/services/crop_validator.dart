import 'package:google_ml_kit/google_ml_kit.dart';
import 'dart:io';

class CropValidator {
  static const List<String> cropLabels = [
    'plant', 'leaf', 'fruit', 'vegetable', 'flower',
    'tomato', 'potato', 'maize', 'corn', 'apple',
    'crop', 'garden', 'orchard', 'field', 'agriculture'
  ];

  static Future<bool> isCropImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final imageLabeler = GoogleMlKit.vision.imageLabeler();
    final List<ImageLabel> labels = await imageLabeler.processImage(inputImage);
    await imageLabeler.close();

    for (final label in labels) {
      final labelText = label.label.toLowerCase();
      final confidence = label.confidence;
      if (cropLabels.any((keyword) => labelText.contains(keyword)) && confidence > 0.7) {
        return true;
      }
    }
    return false;
  }
}