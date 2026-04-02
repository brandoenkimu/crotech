import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/camera_viewmodel.dart';
import '../viewmodels/history_viewmodel.dart';
import '../../data/services/ml_service.dart';
import '../../data/services/gemini_service.dart';
import '../../data/repositories/disease_repository.dart';
import '../../data/models/prediction_model.dart';
import '../../data/models/detection_model.dart';
import '../../data/models/history_model.dart';
import '../../data/models/disease_model.dart' as disease_model;

class ResultScreen extends StatefulWidget {
  final dynamic initialDetection;
  const ResultScreen({super.key, this.initialDetection});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final DiseaseRepository _diseaseRepo = DiseaseRepository();
  final GeminiService _geminiService = GeminiService();
  List<PredictionModel> _predictions = [];
  bool _isAnalyzing = true;
  String? _errorMessage;
  bool _isSaved = false;
  String? _imagePath;
  String? _diseaseName;
  double? _confidence;
  String? _cropType;
  disease_model.Disease? _diseaseDetails;

  @override
  void initState() {
    super.initState();
    _initializeFromDetection();
  }

  void _initializeFromDetection() {
    if (widget.initialDetection is Map<String, dynamic>) {
      final map = widget.initialDetection as Map<String, dynamic>;
      if (map.containsKey('detection') && map['detection'] is Detection) {
        final detection = map['detection'] as Detection;
        setState(() {
          _imagePath = detection.localImagePath;
          _diseaseName = detection.diseaseName;
          _confidence = detection.confidence;
          _cropType = map['cropType'] as String? ?? detection.cropType;
          _predictions = [
            PredictionModel(
              label: detection.diseaseName,
              confidence: detection.confidence,
              cropType: _cropType ?? 'Unknown',
            )
          ];
          _isAnalyzing = false;
          _isSaved = true;
        });
        _loadDiseaseDetails(_diseaseName!, _cropType!);
      }
      return;
    }
    if (widget.initialDetection is Detection) {
      final detection = widget.initialDetection as Detection;
      setState(() {
        _imagePath = detection.localImagePath;
        _diseaseName = detection.diseaseName;
        _confidence = detection.confidence;
        _cropType = detection.cropType;
        _predictions = [
          PredictionModel(
            label: detection.diseaseName,
            confidence: detection.confidence,
            cropType: detection.cropType ?? 'Unknown',
          )
        ];
        _isAnalyzing = false;
        _isSaved = true;
      });
      _loadDiseaseDetails(_diseaseName!, _cropType!);
      return;
    }
    if (widget.initialDetection is DetectionHistory) {
      final history = widget.initialDetection as DetectionHistory;
      setState(() {
        _imagePath = history.imagePath;
        _diseaseName = history.diseaseName;
        _confidence = history.confidence;
        _cropType = history.cropType;
        _predictions = [
          PredictionModel(
            label: history.diseaseName,
            confidence: history.confidence,
            cropType: history.cropType,
          )
        ];
        _isAnalyzing = false;
        _isSaved = true;
      });
      _loadDiseaseDetails(_diseaseName!, _cropType!);
      return;
    }
    _analyzeImage();
  }

  Future<void> _loadDiseaseDetails(String diseaseName, String cropType) async {
    // First try to get from local repository
    var details = _diseaseRepo.getDiseaseByName(diseaseName);
    
    // If not found, try to get from Gemini cache
    if (details == null) {
      final diseaseShortName = diseaseName.split(' - ').last;
      final geminiDetails = _geminiService.getDiseaseDetails(cropType, diseaseShortName);
      
      if (geminiDetails != null) {
        details = disease_model.Disease(
          name: diseaseName,
          cropType: cropType,
          description: geminiDetails['description'] ?? 'No description available',
          causes: [],
          organicTreatments: [],
          chemicalTreatments: [],
          preventionTips: [],
          imageUrl: '',
          severity: geminiDetails['severity'],
          recommendation: geminiDetails['recommendation'],
        );
      }
    }
    
    if (mounted) {
      setState(() {
        _diseaseDetails = details;
      });
    }
  }

  Future<void> _analyzeImage() async {
    try {
      final cameraVM = Provider.of<CameraViewModel>(context, listen: false);
      final imageFile = cameraVM.capturedImage;
      if (imageFile == null) {
        setState(() {
          _errorMessage = 'No image captured';
          _isAnalyzing = false;
        });
        return;
      }
      
      _cropType = _cropType ?? 'Unknown';
      
      final imageBytes = await imageFile.readAsBytes();
      final mlService = MLService();
      
      if (_cropType != 'Unknown') {
        final predictions = await mlService.predictForCrop(imageBytes, _cropType!);
        setState(() {
          _predictions = predictions;
          _isAnalyzing = false;
          _imagePath = imageFile.path;
          if (predictions.isNotEmpty) {
            _diseaseName = predictions.first.label;
            _confidence = predictions.first.confidence;
          }
        });
        
        // Load disease details after analysis
        if (_diseaseName != null && _cropType != null) {
          await _loadDiseaseDetails(_diseaseName!, _cropType!);
        }
      } else {
        final predictions = await mlService.predictForCrop(imageBytes, 'Tomato');
        setState(() {
          _predictions = predictions;
          _isAnalyzing = false;
          _imagePath = imageFile.path;
          if (predictions.isNotEmpty) {
            _diseaseName = predictions.first.label;
            _confidence = predictions.first.confidence;
            if (_cropType == 'Unknown' && predictions.first.label.contains(' - ')) {
              _cropType = predictions.first.label.split(' - ').first;
            }
          }
        });
        
        if (_diseaseName != null && _cropType != null) {
          await _loadDiseaseDetails(_diseaseName!, _cropType!);
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _saveToHistory() async {
    try {
      final cameraVM = Provider.of<CameraViewModel>(context, listen: false);
      final historyVM = Provider.of<HistoryViewModel>(context, listen: false);
      final top = _predictions.isNotEmpty ? _predictions.first : null;
      if (top == null) return;
      
      // Use Gemini details if available, otherwise fallback to local repo
      final diseaseDetails = _diseaseDetails ?? _diseaseRepo.getDiseaseByName(top.label);
      
      final detection = DetectionHistory.fromPrediction(
        imagePath: cameraVM.capturedImage?.path ?? _imagePath ?? '',
        diseaseName: top.label,
        confidence: top.confidence,
        disease: diseaseDetails,
        cropType: _cropType ?? 'Unknown',
      );
      await historyVM.addDetection(detection);
      setState(() => _isSaved = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to history'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Helper widget to display images (local or network)
  Widget _buildResultImage(String? imagePath) {
    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return Hero(
          tag: 'result_image',
          child: Image.file(
            file,
            height: 250,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 250,
              color: Colors.grey[300],
              child: const Center(child: Icon(Icons.broken_image, size: 50)),
            ),
          ),
        );
      }
    }
    
    // Fallback placeholder
    return Container(
      height: 250,
      color: Colors.grey[300],
      child: const Center(child: Icon(Icons.image, size: 50)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis Result'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
        ],
      ),
      body: _isAnalyzing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Analyzing image...'),
                ],
              ),
            )
          : _errorMessage != null
              ? _buildErrorWidget()
              : _buildResultWidget(),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text('Analysis Failed', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultWidget() {
    final top = _predictions.isNotEmpty ? _predictions.first : null;
    final diseaseDetails = _diseaseDetails ?? (top != null ? _diseaseRepo.getDiseaseByName(top.label) : null);
    
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildResultImage(_imagePath),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Main result card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[100],
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.health_and_safety,
                            color: Colors.green[700],
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _diseaseName ?? top?.label ?? 'Unknown',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              if (_cropType != null && _cropType!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    children: [
                                      Icon(Icons.agriculture, size: 14, color: Colors.green),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Crop: $_cropType',
                                        style: const TextStyle(fontSize: 12, color: Colors.green),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: _confidence ?? top?.confidence ?? 0,
                                  backgroundColor: Colors.grey[200],
                                  valueColor: AlwaysStoppedAnimation(
                                    _getConfidenceColor(_confidence ?? top?.confidence ?? 0),
                                  ),
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Confidence: ${((_confidence ?? top?.confidence ?? 0) * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 14, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Disease details (from Gemini or local repository)
                if (diseaseDetails != null) ...[
                  // Severity badge
                  if (diseaseDetails.severity != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getSeverityColor(diseaseDetails.severity!).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _getSeverityColor(diseaseDetails.severity!)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber, size: 16, color: _getSeverityColor(diseaseDetails.severity!)),
                          const SizedBox(width: 4),
                          Text(
                            'Severity: ${diseaseDetails.severity}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _getSeverityColor(diseaseDetails.severity!),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),

                  _buildDetailSection('Description', diseaseDetails.description, Icons.description),

                  // Recommendation
                  if (diseaseDetails.recommendation != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.lightbulb, color: Colors.blue[700]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              diseaseDetails.recommendation!,
                              style: TextStyle(fontWeight: FontWeight.w500, color: Colors.blue[800]),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Causes and treatments (only if available)
                  if (diseaseDetails.causes.isNotEmpty)
                    _buildListSection('Causes', diseaseDetails.causes, Icons.warning, Colors.orange),
                  if (diseaseDetails.organicTreatments.isNotEmpty)
                    _buildListSection('Organic Treatments', diseaseDetails.organicTreatments, Icons.eco, Colors.green),
                  if (diseaseDetails.chemicalTreatments.isNotEmpty)
                    _buildListSection('Chemical Treatments', diseaseDetails.chemicalTreatments, Icons.science, Colors.blue),
                  if (diseaseDetails.preventionTips.isNotEmpty)
                    _buildListSection('Prevention Tips', diseaseDetails.preventionTips, Icons.tips_and_updates, Colors.purple),
                ],

                const SizedBox(height: 16),

                // Other possibilities
                if (_predictions.length > 1)
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Other Possibilities',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          ..._predictions.skip(1).map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(child: Text(p.label)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${(p.confidence * 100).toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: _getConfidenceColor(p.confidence),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('New Scan'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isSaved ? null : _saveToHistory,
                        icon: Icon(_isSaved ? Icons.check : Icons.bookmark),
                        label: Text(_isSaved ? 'Saved' : 'Save'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: _isSaved ? Colors.green : null,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(String title, String content, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.green),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(content, style: const TextStyle(height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildListSection(String title, List<String> items, IconData icon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(fontSize: 16, color: color)),
                    Expanded(child: Text(item, style: const TextStyle(height: 1.5))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.8) return Colors.green;
    if (confidence >= 0.5) return Colors.orange;
    return Colors.red;
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}