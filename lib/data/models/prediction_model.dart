class PredictionModel {
  final String label;
  final double confidence;
  final String cropType; // NEW: which crop (tomato, potato, maize, apple)

  PredictionModel({
    required this.label,
    required this.confidence,
    required this.cropType,
  });

  factory PredictionModel.fromMap(Map<String, dynamic> map) {
    return PredictionModel(
      label: map['label'] ?? '',
      confidence: map['confidence']?.toDouble() ?? 0.0,
      cropType: map['cropType'] ?? 'Unknown',
    );
  }
}