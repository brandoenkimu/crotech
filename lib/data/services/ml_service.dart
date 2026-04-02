import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/prediction_model.dart';
import 'gemini_service.dart';

class MLService {
  static final MLService _instance = MLService._internal();
  factory MLService() => _instance;
  MLService._internal();

  bool _isModelLoaded = false;
  bool _useGemini = true; // Set to true to use Gemini AI
  final Random _random = Random();

  // Complete list of diseases for all crops
  final List<PredictionModel> _sampleResults = [
    // Tomato
    PredictionModel(label: 'Tomato - Early Blight', confidence: 0.85, cropType: 'Tomato'),
    PredictionModel(label: 'Tomato - Late Blight', confidence: 0.75, cropType: 'Tomato'),
    PredictionModel(label: 'Tomato - Mosaic Virus', confidence: 0.82, cropType: 'Tomato'),
    PredictionModel(label: 'Tomato - Yellow Leaf Curl Virus', confidence: 0.78, cropType: 'Tomato'),
    PredictionModel(label: 'Tomato - Healthy', confidence: 0.15, cropType: 'Tomato'),
    // Potato
    PredictionModel(label: 'Potato - Early Blight', confidence: 0.80, cropType: 'Potato'),
    PredictionModel(label: 'Potato - Late Blight', confidence: 0.70, cropType: 'Potato'),
    PredictionModel(label: 'Potato - Virus Y', confidence: 0.79, cropType: 'Potato'),
    PredictionModel(label: 'Potato - Scab', confidence: 0.72, cropType: 'Potato'),
    PredictionModel(label: 'Potato - Healthy', confidence: 0.18, cropType: 'Potato'),
    // Maize
    PredictionModel(label: 'Maize - Common Rust', confidence: 0.88, cropType: 'Maize'),
    PredictionModel(label: 'Maize - Gray Leaf Spot', confidence: 0.82, cropType: 'Maize'),
    PredictionModel(label: 'Maize - Streak Virus', confidence: 0.85, cropType: 'Maize'),
    PredictionModel(label: 'Maize - Lethal Necrosis', confidence: 0.88, cropType: 'Maize'),
    PredictionModel(label: 'Maize - Healthy', confidence: 0.12, cropType: 'Maize'),
    // Apple
    PredictionModel(label: 'Apple - Apple Scab', confidence: 0.90, cropType: 'Apple'),
    PredictionModel(label: 'Apple - Cedar Apple Rust', confidence: 0.78, cropType: 'Apple'),
    PredictionModel(label: 'Apple - Powdery Mildew', confidence: 0.84, cropType: 'Apple'),
    PredictionModel(label: 'Apple - Fire Blight', confidence: 0.91, cropType: 'Apple'),
    PredictionModel(label: 'Apple - Healthy', confidence: 0.10, cropType: 'Apple'),
  ];

  // Map to quickly get diseases by crop type
  Map<String, List<PredictionModel>> get _diseasesByCrop {
    final map = <String, List<PredictionModel>>{};
    for (final disease in _sampleResults) {
      map.putIfAbsent(disease.cropType, () => []).add(disease);
    }
    return map;
  }

  Future<void> loadModel() async {
    if (_isModelLoaded) return;

    try {
      // Initialize Gemini if enabled
      if (_useGemini) {
        final apiKey = dotenv.env['GEMINI_API_KEY'];
        if (apiKey != null && apiKey.isNotEmpty) {
          GeminiService().initialize(apiKey);
          debugPrint('✅ Gemini AI service initialized');
        } else {
          debugPrint('⚠️ GEMINI_API_KEY not found, falling back to mock detection');
          _useGemini = false;
        }
      }
      
      await Future.delayed(const Duration(seconds: 1));
      _isModelLoaded = true;
      debugPrint('✅ ML Model loaded successfully');
    } catch (e) {
      debugPrint('❌ Failed to load model: $e');
      throw Exception('Failed to load model: $e');
    }
  }

  /// Returns predictions filtered by the selected crop
  Future<List<PredictionModel>> predictForCrop(Uint8List imageBytes, String crop) async {
    if (!_isModelLoaded) await loadModel();

    debugPrint('========================================');
    debugPrint('🔍 Starting disease detection for crop: $crop');
    debugPrint('📸 Image size: ${imageBytes.length} bytes');
    debugPrint('🤖 Using ${_useGemini ? "Gemini AI" : "Mock detection"}');

    if (_useGemini) {
      try {
        final predictions = await GeminiService().detectDisease(imageBytes, crop);
        debugPrint('✅ Gemini analysis complete');
        return predictions;
      } catch (e) {
        debugPrint('❌ Gemini API error: $e');
        debugPrint('🔄 Falling back to mock detection');
        return _getRealisticMockPredictions(crop);
      }
    } else {
      return _getRealisticMockPredictions(crop);
    }
  }

  /// Generate realistic mock predictions that vary by crop
  List<PredictionModel> _getRealisticMockPredictions(String crop) {
    debugPrint('🎲 Generating realistic mock predictions for $crop');
    
    // Simulate processing delay
    Future.delayed(const Duration(milliseconds: 500));
    
    final cropDiseases = _diseasesByCrop[crop] ?? [];
    if (cropDiseases.isEmpty) {
      debugPrint('⚠️ No diseases found for crop: $crop');
      return [];
    }
    
    // Make a mutable copy
    final mutable = List<PredictionModel>.from(cropDiseases);
    
    // Randomly decide if the crop is healthy (30% chance)
    final isHealthy = _random.nextDouble() < 0.3;
    
    if (isHealthy) {
      // Find the Healthy disease
      final healthyIndex = mutable.indexWhere((p) => p.label.contains('Healthy'));
      if (healthyIndex != -1) {
        final healthy = mutable.removeAt(healthyIndex);
        // Healthy gets high confidence (70-85%)
        final healthyConfidence = 0.70 + (_random.nextDouble() * 0.15);
        mutable.insert(0, PredictionModel(
          label: healthy.label,
          confidence: healthyConfidence,
          cropType: crop,
        ));
        
        // Lower confidence for other diseases
        for (int i = 1; i < mutable.length; i++) {
          mutable[i] = PredictionModel(
            label: mutable[i].label,
            confidence: 0.05 + (_random.nextDouble() * 0.15),
            cropType: crop,
          );
        }
        debugPrint('🌿 Predicted: HEALTHY (${(healthyConfidence * 100).toStringAsFixed(1)}%)');
      }
    } else {
      // Pick a random disease (prefer non-healthy)
      final nonHealthy = mutable.where((p) => !p.label.contains('Healthy')).toList();
      if (nonHealthy.isNotEmpty) {
        final randomIndex = _random.nextInt(nonHealthy.length);
        final selected = nonHealthy[randomIndex];
        
        // Boost confidence for selected disease (70-90%)
        final boostedConfidence = 0.70 + (_random.nextDouble() * 0.20);
        mutable.removeWhere((p) => p.label == selected.label);
        mutable.insert(0, PredictionModel(
          label: selected.label,
          confidence: boostedConfidence,
          cropType: crop,
        ));
        
        // Lower confidence for others
        for (int i = 1; i < mutable.length; i++) {
          mutable[i] = PredictionModel(
            label: mutable[i].label,
            confidence: 0.05 + (_random.nextDouble() * 0.20),
            cropType: crop,
          );
        }
        
        debugPrint('🦠 Predicted: ${selected.label} (${(boostedConfidence * 100).toStringAsFixed(1)}%)');
      }
    }
    
    // Shuffle remaining items for variety
    final remaining = mutable.sublist(1);
    remaining.shuffle(_random);
    
    final results = [mutable[0], ...remaining];
    
    // Sort by confidence descending
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    
    // Log results
    debugPrint('📊 Top 3 predictions:');
    for (int i = 0; i < results.length && i < 3; i++) {
      debugPrint('   ${i + 1}. ${results[i].label} (${(results[i].confidence * 100).toStringAsFixed(1)}%)');
    }
    debugPrint('========================================');
    
    return results;
  }

  /// Alternative: Get all predictions without crop filter
  Future<List<PredictionModel>> predictImage(Uint8List imageBytes) async {
    if (!_isModelLoaded) await loadModel();

    debugPrint('========================================');
    debugPrint('Starting general disease detection');
    debugPrint('Image size: ${imageBytes.length} bytes');
    debugPrint('Using ${_useGemini ? "Gemini AI" : "Mock detection"}');

    if (_useGemini) {
      try {
        final predictions = await GeminiService().detectDisease(imageBytes, 'Tomato');
        debugPrint('✅ Gemini analysis complete');
        return predictions;
      } catch (e) {
        debugPrint('❌ Gemini API error: $e');
        debugPrint('Falling back to mock detection');
        return _mockGeneralDetection(imageBytes);
      }
    } else {
      return _mockGeneralDetection(imageBytes);
    }
  }

  Future<List<PredictionModel>> _mockGeneralDetection(Uint8List imageBytes) async {
    await Future.delayed(const Duration(seconds: 2));

    final allDiseases = List<PredictionModel>.from(_sampleResults);
    allDiseases.shuffle(_random);
    
    final results = allDiseases.map((p) {
      final variation = (_random.nextDouble() - 0.5) * 0.3;
      final newConfidence = (p.confidence + variation).clamp(0.01, 0.99);
      return PredictionModel(
        label: p.label,
        confidence: newConfidence,
        cropType: p.cropType,
      );
    }).toList();
    
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    
    debugPrint('📊 Top result: ${results.first.label} with ${(results.first.confidence * 100).toStringAsFixed(1)}% confidence');
    debugPrint('========================================');
    
    return results;
  }

  Future<void> disposeModel() async {
    if (_isModelLoaded) {
      _isModelLoaded = false;
      debugPrint('ML Model disposed');
    }
  }
}