import 'package:flutter/material.dart';
import 'dart:io';
import '../../data/services/detection_service.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/gemini_service.dart';
import '../../data/models/detection_model.dart';

class DetectionViewModel extends ChangeNotifier {
  final DetectionService _detectionService = DetectionService();
  final AuthService _authService = AuthService();
  final GeminiService _geminiService = GeminiService();

  List<Detection> _userDetections = [];
  List<Detection> _publicFeed = [];
  Detection? _selectedDetection;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isUploading = false;

  String? get currentUserId => _authService.currentUser?.uid;

  List<Detection> get userDetections => _userDetections;
  List<Detection> get publicFeed => _publicFeed;
  Detection? get selectedDetection => _selectedDetection;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isUploading => _isUploading;

  void listenToUserDetections(String userId) {
    debugPrint('📱 Starting real-time listener for user detections: $userId');
    _detectionService.getUserDetections(userId).listen((detections) {
      debugPrint('📱 Received ${detections.length} detections for user $userId');
      _userDetections = detections;
      notifyListeners();
    }, onError: (error) {
      debugPrint('❌ Error in user detections stream: $error');
      _errorMessage = error.toString();
      notifyListeners();
    });
  }

  void listenToPublicFeed() {
    debugPrint('📱 Starting real-time listener for public feed');
    _detectionService.getPublicFeed().listen((detections) {
      debugPrint('📱 Received ${detections.length} public detections');
      _publicFeed = detections;
      notifyListeners();
    }, onError: (error) {
      debugPrint('❌ Error in public feed stream: $error');
      _errorMessage = error.toString();
      notifyListeners();
    });
  }

  /// Load user detections once (non-streaming) - useful for refreshing after upload
  Future<void> loadUserDetections() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        debugPrint('📱 Loading detections for user: ${currentUser.uid}');
        final detections = await _detectionService.getUserDetections(currentUser.uid).first;
        _userDetections = detections;
        _errorMessage = null;
        debugPrint('✅ Loaded ${detections.length} detections');
      } else {
        debugPrint('⚠️ No user logged in, cannot load detections');
        _userDetections = [];
      }
    } catch (e) {
      _errorMessage = 'Failed to load detections: $e';
      debugPrint('❌ Error loading user detections: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get Gemini disease details if available
  Map<String, dynamic>? _getGeminiDiseaseDetails(String diseaseName, String cropType) {
    final diseaseShortName = diseaseName.split(' - ').last;
    return _geminiService.getDiseaseDetails(cropType, diseaseShortName);
  }

  Future<Detection?> uploadDetection({
    required File imageFile,
    required String diseaseName,
    required double confidence,
    required String cropType,
    Map<String, dynamic>? diseaseDetails,
    String? notes,
    bool isPublic = true,
    List<String>? tags,
  }) async {
    _isUploading = true;
    _errorMessage = null;
    notifyListeners();

    debugPrint('========================================');
    debugPrint('📤 UploadDetection called');
    debugPrint('Disease: $diseaseName');
    debugPrint('Confidence: $confidence');
    debugPrint('Crop: $cropType');
    debugPrint('Image path: ${imageFile.path}');
    debugPrint('========================================');

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        debugPrint('❌ No authenticated user found');
        throw Exception('User not authenticated');
      }
      debugPrint('✅ User authenticated: ${currentUser.uid}');

      final userData = await _authService.getUserData(currentUser.uid);
      if (userData == null) {
        debugPrint('❌ User data not found for UID: ${currentUser.uid}');
        throw Exception('User data not found');
      }
      debugPrint('✅ User data loaded: ${userData.username}');

      // Try to get Gemini disease details if not provided
      Map<String, dynamic>? finalDiseaseDetails = diseaseDetails;
      if (finalDiseaseDetails == null) {
        final geminiDetails = _getGeminiDiseaseDetails(diseaseName, cropType);
        if (geminiDetails != null) {
          debugPrint('📝 Adding Gemini disease details to detection');
          finalDiseaseDetails = {
            'description': geminiDetails['description'],
            'severity': geminiDetails['severity'],
            'recommendation': geminiDetails['recommendation'],
            'source': 'gemini', // Track that this came from Gemini
          };
        }
      }

      final detection = await _detectionService.uploadDetection(
        userId: currentUser.uid,
        username: userData.username,
        userPhotoURL: userData.photoURL,
        diseaseName: diseaseName,
        confidence: confidence,
        imageFile: imageFile,
        diseaseDetails: finalDiseaseDetails,
        notes: notes,
        isPublic: isPublic,
        tags: tags,
        cropType: cropType,
      );

      debugPrint('✅ Detection uploaded successfully with ID: ${detection.id}');
      if (finalDiseaseDetails != null && finalDiseaseDetails['source'] == 'gemini') {
        debugPrint('📝 Gemini analysis included:');
        debugPrint('   Description: ${finalDiseaseDetails['description']}');
        debugPrint('   Severity: ${finalDiseaseDetails['severity']}');
        debugPrint('   Recommendation: ${finalDiseaseDetails['recommendation']}');
      }
      debugPrint('========================================');

      // Refresh the user detections list after successful upload
      await loadUserDetections();

      return detection;
    } catch (e) {
      debugPrint('❌ Upload detection error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      _errorMessage = e.toString();
      return null;
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  void selectDetection(Detection detection) {
    debugPrint('🔍 Selected detection: ${detection.id} - ${detection.diseaseName}');
    _selectedDetection = detection;
    notifyListeners();
  }

  void clearSelectedDetection() {
    debugPrint('🔍 Cleared selected detection');
    _selectedDetection = null;
    notifyListeners();
  }

  Future<void> toggleLike(String detectionId) async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    debugPrint('❤️ Toggling like for detection: $detectionId');
    try {
      await _detectionService.toggleLike(detectionId, currentUser.uid);
      debugPrint('✅ Like toggled successfully');
      // Refresh the public feed to show updated like counts
      listenToPublicFeed();
    } catch (e) {
      debugPrint('❌ Error toggling like: $e');
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> deleteDetection(String detectionId, String imageURL) async {
    debugPrint('🗑️ Deleting detection: $detectionId');
    try {
      await _detectionService.deleteDetection(detectionId, imageURL);
      debugPrint('✅ Detection deleted successfully');
      await loadUserDetections(); // Refresh after deletion
      listenToPublicFeed(); // Also refresh public feed
      return true;
    } catch (e) {
      debugPrint('❌ Error deleting detection: $e');
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<List<Detection>> searchDetections(String query) async {
    debugPrint('🔍 Searching detections for: $query');
    try {
      final results = await _detectionService.searchDetections(query);
      debugPrint('✅ Found ${results.length} results for "$query"');
      return results;
    } catch (e) {
      debugPrint('❌ Search error: $e');
      _errorMessage = e.toString();
      notifyListeners();
      return [];
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}