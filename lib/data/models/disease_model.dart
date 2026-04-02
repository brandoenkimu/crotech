class Disease {
  final String name;
  final String cropType; // e.g., 'Tomato', 'Potato', 'Maize', 'Apple'
  final String description;
  final List<String> causes;
  final List<String> organicTreatments;
  final List<String> chemicalTreatments;
  final List<String> preventionTips;
  final String imageUrl;
  final String? severity; // optional: low, medium, high
  final String? recommendation; // optional: general advice

  Disease({
    required this.name,
    required this.cropType,
    required this.description,
    required this.causes,
    required this.organicTreatments,
    required this.chemicalTreatments,
    required this.preventionTips,
    required this.imageUrl,
    this.severity,
    this.recommendation,
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    return Disease(
      name: json['name'],
      cropType: json['cropType'] ?? 'Unknown',
      description: json['description'],
      causes: List<String>.from(json['causes']),
      organicTreatments: List<String>.from(json['organicTreatments']),
      chemicalTreatments: List<String>.from(json['chemicalTreatments']),
      preventionTips: List<String>.from(json['preventionTips']),
      imageUrl: json['imageUrl'],
      severity: json['severity'],
      recommendation: json['recommendation'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'cropType': cropType,
      'description': description,
      'causes': causes,
      'organicTreatments': organicTreatments,
      'chemicalTreatments': chemicalTreatments,
      'preventionTips': preventionTips,
      'imageUrl': imageUrl,
      'severity': severity,
      'recommendation': recommendation,
    };
  }
}

class PredictionResult {
  final String diseaseName;
  final double confidence;
  final Disease? diseaseDetails;
  final String cropType; // to identify which crop the detection belongs to

  PredictionResult({
    required this.diseaseName,
    required this.confidence,
    this.diseaseDetails,
    required this.cropType,
  });
}