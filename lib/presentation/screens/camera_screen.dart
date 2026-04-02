import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:go_router/go_router.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:path_provider/path_provider.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/detection_viewmodel.dart';
import '../../data/services/ml_service.dart';

class CameraScreen extends StatefulWidget {
  final String? initialCrop;
  final String? initialSource;
  const CameraScreen({super.key, this.initialCrop, this.initialSource});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  final ImagePicker _picker = ImagePicker();
  final MLService _mlService = MLService();

  File? _capturedImage;
  bool _isValidating = false;
  bool _isAnalyzing = false;
  String? _analysisResult;
  double? _confidence;
  List<String> _suggestions = [];
  bool _isSaved = false;
  bool _isSaving = false;
  String? _errorMessage;

  final List<String> _crops = ['Tomato', 'Potato', 'Maize', 'Apple'];
  late String _selectedCrop;

  static const List<String> _cropKeywords = [
    'plant', 'leaf', 'fruit', 'vegetable', 'flower',
    'tomato', 'potato', 'maize', 'corn', 'apple',
    'crop', 'garden', 'orchard', 'field', 'agriculture', 'leafy'
  ];

  static const Map<String, String> _keywordToCrop = {
    'tomato': 'Tomato',
    'potato': 'Potato',
    'maize': 'Maize',
    'corn': 'Maize',
    'apple': 'Apple',
  };

  @override
  void initState() {
    super.initState();
    _selectedCrop = widget.initialCrop ?? 'Tomato';

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack)),
    );
    _animationController.forward();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final cameraStatus = await Permission.camera.status;
    final storageStatus = await Permission.storage.status;
    if (!cameraStatus.isGranted || !storageStatus.isGranted) {
      if (mounted) _showPermissionDialog();
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Permissions Required'),
        content: const Text('This app needs camera and storage permissions to scan crops and save results.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // Save image permanently to app documents directory
  Future<File?> _saveImagePermanently(File tempImage) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'detection_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final permanentFile = File('${appDir.path}/$fileName');
      await tempImage.copy(permanentFile.path);
      debugPrint('📁 Image saved permanently to: ${permanentFile.path}');
      return permanentFile;
    } catch (e) {
      debugPrint('❌ Failed to save image permanently: $e');
      return null;
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (photo != null && mounted) {
        final tempFile = File(photo.path);
        final permanentFile = await _saveImagePermanently(tempFile);
        setState(() {
          _capturedImage = permanentFile ?? tempFile;
          _analysisResult = null;
          _confidence = null;
          _suggestions = [];
          _isSaved = false;
          _isSaving = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        final tempFile = File(image.path);
        final permanentFile = await _saveImagePermanently(tempFile);
        setState(() {
          _capturedImage = permanentFile ?? tempFile;
          _analysisResult = null;
          _confidence = null;
          _suggestions = [];
          _isSaved = false;
          _isSaving = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<({bool isCrop, String? detectedCrop})> _validateAndDetectCrop(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final imageLabeler = GoogleMlKit.vision.imageLabeler();
    try {
      final List<ImageLabel> labels = await imageLabeler.processImage(inputImage);
      bool isCrop = false;
      String? detectedCrop;
      for (final label in labels) {
        final labelText = label.label.toLowerCase();
        final confidence = label.confidence;
        if (_cropKeywords.any((keyword) => labelText.contains(keyword)) && confidence > 0.5) {
          isCrop = true;
          for (final entry in _keywordToCrop.entries) {
            if (labelText.contains(entry.key)) {
              detectedCrop = entry.value;
              break;
            }
          }
        }
      }
      return (isCrop: isCrop, detectedCrop: detectedCrop);
    } finally {
      await imageLabeler.close();
    }
  }

  Future<void> _validateAndAnalyze() async {
    if (_capturedImage == null) return;
    setState(() => _isValidating = true);
    final result = await _validateAndDetectCrop(_capturedImage!);
    setState(() => _isValidating = false);

    if (!result.isCrop) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please take a clear photo of a crop leaf or plant.'),
            backgroundColor: Colors.orange,
          ),
        );
        _resetCamera();
      }
      return;
    }

    if (result.detectedCrop != null && result.detectedCrop != _selectedCrop) {
      setState(() {
        _selectedCrop = result.detectedCrop!;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🌾 Crop detected: $_selectedCrop'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }

    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    if (!authVM.isAuthenticated) {
      if (mounted) _showLoginPrompt();
      return;
    }

    await _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    if (_capturedImage == null) return;
    setState(() => _isAnalyzing = true);
    try {
      debugPrint('🔍 Starting disease analysis for crop: $_selectedCrop');
      final imageBytes = await _capturedImage!.readAsBytes();
      final predictions = await _mlService.predictForCrop(imageBytes, _selectedCrop);
      if (mounted) {
        if (predictions.isNotEmpty) {
          final top = predictions.first;
          setState(() {
            _analysisResult = top.label;
            _confidence = top.confidence;
            _suggestions = predictions.skip(1).map((p) => p.label).take(3).toList();
          });
          debugPrint('✅ Analysis complete: ${top.label} (${(top.confidence * 100).toStringAsFixed(1)}%)');
          // Auto-save immediately after analysis
          if (!_isSaved && !_isSaving) {
            await _saveToHistory();
          }
        } else {
          debugPrint('⚠️ No predictions returned for crop: $_selectedCrop');
          setState(() {
            _analysisResult = 'No disease detected for $_selectedCrop';
            _confidence = 0.0;
            _suggestions = [];
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('No matching disease found for $_selectedCrop. Try a different crop.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('❌ Analysis error: $e');
      setState(() {
        _errorMessage = e.toString();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Analysis failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _saveToHistory() async {
    if (_capturedImage == null) return;
    if (_analysisResult == null || _analysisResult == 'No disease detected for $_selectedCrop') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No disease detected to save'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final detectionVM = Provider.of<DetectionViewModel>(context, listen: false);
    
    if (!authVM.isAuthenticated) {
      if (mounted) _showLoginPrompt();
      return;
    }
    
    if (_isSaved || _isSaving) return;
    
    setState(() => _isSaving = true);
    
    try {
      debugPrint('========================================');
      debugPrint('💾 Saving detection to Firestore...');
      debugPrint('👤 User ID: ${authVM.currentUser?.uid}');
      debugPrint('👤 Username: ${authVM.currentUser?.username}');
      debugPrint('🦠 Disease: $_analysisResult');
      debugPrint('📊 Confidence: $_confidence');
      debugPrint('🌾 Crop: $_selectedCrop');
      debugPrint('📁 Image path: ${_capturedImage!.path}');
      debugPrint('========================================');
      
      final detection = await detectionVM.uploadDetection(
        imageFile: _capturedImage!,
        diseaseName: _analysisResult!,
        confidence: _confidence ?? 0.0,
        notes: null,
        isPublic: true,
        tags: _analysisResult!.split(' - '),
        cropType: _selectedCrop,
      );
      
      if (mounted && detection != null) {
        setState(() => _isSaved = true);
        debugPrint('✅ Detection saved successfully!');
        debugPrint('📝 Detection ID: ${detection.id}');
        debugPrint('📁 Permanent image path: ${detection.localImagePath}');
        debugPrint('========================================');
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Detection saved to your profile!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        
        await detectionVM.loadUserDetections();
        context.push('/result', extra: {'detection': detection, 'cropType': _selectedCrop});
      } else {
        debugPrint('❌ Detection returned null - upload may have failed');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save detection. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error saving detection: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: ${e.toString().split('\n').first}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showLoginPrompt() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign In Required'),
        content: const Text('Please sign in to save your detection results and share with the community.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.push('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }

  void _resetCamera() {
    setState(() {
      _capturedImage = null;
      _analysisResult = null;
      _confidence = null;
      _suggestions = [];
      _isSaved = false;
      _isSaving = false;
      _errorMessage = null;
    });
    _animationController.reset();
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crop Scanner'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: DropdownButton<String>(
              value: _selectedCrop,
              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              underline: const SizedBox(),
              dropdownColor: Colors.green.shade800,
              style: const TextStyle(color: Colors.white),
              items: _crops.map((crop) => DropdownMenuItem(
                value: crop,
                child: Text(crop),
              )).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedCrop = value);
              },
            ),
          ),
          if (_capturedImage != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _resetCamera,
              color: Colors.white,
            ),
          if (!authVM.isAuthenticated)
            TextButton(
              onPressed: () => context.push('/login'),
              child: const Text('Sign In', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) => FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(scale: _scaleAnimation, child: child),
        ),
        child: _capturedImage == null ? _buildCaptureOptions() : _buildAnalysisView(),
      ),
    );
  }

  Widget _buildCaptureOptions() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.green.shade700, Colors.green.shade300]),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),
            TweenAnimationBuilder(
              duration: const Duration(seconds: 2),
              tween: Tween<double>(begin: 0, end: 2 * 3.14159),
              builder: (_, angle, __) => Transform.rotate(
                angle: angle,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.agriculture, size: 80, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Scan Your Crop',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Take a photo or choose from gallery to detect crop diseases instantly',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.9)),
              ),
            ),
            const Spacer(flex: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ElevatedButton(
                onPressed: _takePhoto,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.green.shade700,
                  minimumSize: const Size(double.infinity, 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.camera_alt, size: 28),
                    SizedBox(width: 12),
                    Text('Take Photo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: OutlinedButton(
                onPressed: _pickFromGallery,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white, width: 2),
                  minimumSize: const Size(double.infinity, 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.photo_library, size: 28),
                    SizedBox(width: 12),
                    Text('Choose from Gallery', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisView() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(image: FileImage(_capturedImage!), fit: BoxFit.cover),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.camera_alt, color: Colors.white),
                        onPressed: _takePhoto,
                      ),
                      IconButton(
                        icon: const Icon(Icons.photo_library, color: Colors.white),
                        onPressed: _pickFromGallery,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _resetCamera,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_analysisResult == null && !_isValidating && !_isAnalyzing)
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: _validateAndAnalyze,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.search, size: 24),
                          SizedBox(width: 12),
                          Text('Analyze Image', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                if (_isValidating)
                  Container(
                    padding: const EdgeInsets.all(30),
                    child: const Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 20),
                        Text('Verifying crop...'),
                        SizedBox(height: 8),
                        Text('Please wait', style: TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                  ),
                if (_isAnalyzing)
                  Container(
                    padding: const EdgeInsets.all(30),
                    child: const Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 20),
                        Text('Analyzing disease...'),
                        SizedBox(height: 8),
                        Text('This may take a few seconds', style: TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                  ),
                if (_analysisResult != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.health_and_safety, color: Colors.green),
                            SizedBox(width: 8),
                            Text('Detection Result', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Column(
                            children: [
                              Text(
                                _analysisResult!,
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _getConfidenceColor().withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(_getConfidenceIcon(), color: _getConfidenceColor()),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Confidence: ${(_confidence! * 100).toStringAsFixed(1)}%',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _getConfidenceColor()),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_suggestions.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Other possibilities:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          ..._suggestions.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [const Icon(Icons.arrow_right, size: 20), Expanded(child: Text(s))],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _resetCamera,
                          icon: const Icon(Icons.refresh),
                          label: const Text('New Scan'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isSaved || _isSaving ? null : _saveToHistory,
                          icon: _isSaving 
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Icon(_isSaved ? Icons.check : Icons.save),
                          label: Text(_isSaved ? 'Saved' : (_isSaving ? 'Saving...' : 'Save')),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            backgroundColor: _isSaved ? Colors.green : null,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      'Error: $_errorMessage',
                      style: TextStyle(color: Colors.red[700], fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor() => _confidence == null
      ? Colors.grey
      : _confidence! >= 0.8
          ? Colors.green
          : _confidence! >= 0.5
              ? Colors.orange
              : Colors.red;

  IconData _getConfidenceIcon() => _confidence == null
      ? Icons.help
      : _confidence! >= 0.8
          ? Icons.check_circle
          : _confidence! >= 0.5
              ? Icons.warning
              : Icons.error;

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}