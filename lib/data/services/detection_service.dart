import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/detection_model.dart';

class DetectionService {
  static final DetectionService _instance = DetectionService._internal();
  factory DetectionService() => _instance;
  DetectionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Upload detection - NO Firebase Storage (images stored locally only)
  Future<Detection> uploadDetection({
    required String userId,
    required String username,
    String? userPhotoURL,
    required String diseaseName,
    required double confidence,
    required File imageFile,
    required String cropType,
    Map<String, dynamic>? diseaseDetails,
    String? notes,
    bool isPublic = true,
    List<String>? tags,
  }) async {
    try {
      debugPrint('========================================');
      debugPrint('📤 Saving detection to Firestore...');
      debugPrint('👤 User ID: $userId');
      debugPrint('👤 Username: $username');
      debugPrint('🦠 Disease: $diseaseName');
      debugPrint('📊 Confidence: $confidence');
      debugPrint('🌾 Crop Type: $cropType');
      debugPrint('📁 Local image path: ${imageFile.path}');
      debugPrint('📦 Image exists: ${await imageFile.exists()}');
      debugPrint('📏 File size: ${await imageFile.length()} bytes');
      debugPrint('========================================');

      // Check if image exists
      if (!await imageFile.exists()) {
        throw Exception('Image file does not exist at path: ${imageFile.path}');
      }

      // Create detection object - store local image path only
      final detectionId = _firestore.collection('detections').doc().id;
      final detection = Detection(
        id: detectionId,
        userId: userId,
        username: username,
        userPhotoURL: userPhotoURL,
        diseaseName: diseaseName,
        confidence: confidence,
        imageURL: '', // No cloud URL
        localImagePath: imageFile.path, // Store local path
        diseaseDetails: diseaseDetails,
        timestamp: DateTime.now(),
        notes: notes,
        isPublic: isPublic,
        tags: tags ?? [],
        cropType: cropType,
      );

      debugPrint('✅ Detection object created with ID: $detectionId');

      // Save to Firestore
      await _firestore
          .collection('detections')
          .doc(detection.id)
          .set(detection.toFirestore());

      debugPrint('✅ Detection saved to Firestore');

      // Update user's detection count
      await _firestore.collection('users').doc(userId).update({
        'totalDetections': FieldValue.increment(1),
      });
      
      debugPrint('✅ User detection count updated');
      debugPrint('========================================');
      debugPrint('🎉 Detection saved successfully!');
      debugPrint('========================================');

      return detection;
    } catch (e) {
      debugPrint('❌ Save detection error: $e');
      debugPrint('📚 Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  // Get user's detections with error handling
  Stream<List<Detection>> getUserDetections(String userId) {
    debugPrint('📱 Fetching detections for user: $userId');
    return _firestore
        .collection('detections')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .handleError((error) {
          debugPrint('❌ Error fetching user detections: $error');
          return Stream.error(error);
        })
        .map((snapshot) {
          debugPrint('📊 Found ${snapshot.docs.length} detections for user $userId');
          return snapshot.docs
              .map((doc) => Detection.fromFirestore(doc))
              .toList();
        });
  }

  // Get public detections feed with error handling
  Stream<List<Detection>> getPublicFeed() {
    debugPrint('📱 Fetching public feed');
    return _firestore
        .collection('detections')
        .where('isPublic', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .handleError((error) {
          debugPrint('❌ Error fetching public feed: $error');
          return Stream.error(error);
        })
        .map((snapshot) {
          debugPrint('📊 Found ${snapshot.docs.length} public detections');
          return snapshot.docs
              .map((doc) => Detection.fromFirestore(doc))
              .toList();
        });
  }

  // Get detections by disease
  Stream<List<Detection>> getDetectionsByDisease(String diseaseName) {
    return _firestore
        .collection('detections')
        .where('diseaseName', isEqualTo: diseaseName)
        .where('isPublic', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Detection.fromFirestore(doc))
              .toList();
        });
  }

  // Get detections by crop type
  Stream<List<Detection>> getDetectionsByCropType(String cropType) {
    return _firestore
        .collection('detections')
        .where('cropType', isEqualTo: cropType)
        .where('isPublic', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Detection.fromFirestore(doc))
              .toList();
        });
  }

  // Like/unlike detection
  Future<void> toggleLike(String detectionId, String userId) async {
    final detectionRef = _firestore.collection('detections').doc(detectionId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(detectionRef);
      if (!snapshot.exists) return;

      final likedBy = List<String>.from(snapshot.data()?['likedBy'] ?? []);

      if (likedBy.contains(userId)) {
        likedBy.remove(userId);
        transaction.update(detectionRef, {
          'likes': FieldValue.increment(-1),
          'likedBy': likedBy,
        });
        debugPrint('❤️ User $userId unliked detection $detectionId');
      } else {
        likedBy.add(userId);
        transaction.update(detectionRef, {
          'likes': FieldValue.increment(1),
          'likedBy': likedBy,
        });
        debugPrint('❤️ User $userId liked detection $detectionId');
      }
    });
  }

  // Add comment
  Future<void> addComment(String detectionId, String userId, String username, String comment) async {
    final commentRef = _firestore
        .collection('detections')
        .doc(detectionId)
        .collection('comments')
        .doc();

    await commentRef.set({
      'userId': userId,
      'username': username,
      'comment': comment,
      'timestamp': Timestamp.now(),
    });

    // Increment comment count
    await _firestore.collection('detections').doc(detectionId).update({
      'comments': FieldValue.increment(1),
    });
    
    debugPrint('💬 Comment added to detection $detectionId by $username');
  }

  // Get comments for a detection
  Stream<QuerySnapshot> getComments(String detectionId) {
    return _firestore
        .collection('detections')
        .doc(detectionId)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Delete detection
  Future<void> deleteDetection(String detectionId, String imageURL) async {
    debugPrint('🗑️ Deleting detection: $detectionId');
    
    // Delete from Firestore only (image is local, no need to delete from cloud)
    await _firestore.collection('detections').doc(detectionId).delete();
    debugPrint('✅ Detection deleted from Firestore');
  }

  // Search detections with better error handling
  Future<List<Detection>> searchDetections(String query) async {
    try {
      debugPrint('🔍 Searching detections for: $query');
      final snapshot = await _firestore
          .collection('detections')
          .where('isPublic', isEqualTo: true)
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      final results = snapshot.docs
          .map((doc) => Detection.fromFirestore(doc))
          .where((detection) =>
              detection.diseaseName.toLowerCase().contains(query.toLowerCase()) ||
              detection.notes?.toLowerCase().contains(query.toLowerCase()) == true ||
              detection.cropType?.toLowerCase().contains(query.toLowerCase()) == true)
          .toList();
      
      debugPrint('✅ Found ${results.length} results for query: $query');
      return results;
    } catch (e) {
      debugPrint('❌ Search error: $e');
      return [];
    }
  }

  // Get detection by ID
  Future<Detection?> getDetectionById(String detectionId) async {
    try {
      final doc = await _firestore.collection('detections').doc(detectionId).get();
      if (doc.exists) {
        return Detection.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint('❌ Error fetching detection: $e');
      return null;
    }
  }

  // Get user detection count
  Future<int> getUserDetectionCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('detections')
          .where('userId', isEqualTo: userId)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      debugPrint('❌ Error getting detection count: $e');
      return 0;
    }
  }

  // Get all detections (admin)
  Future<List<Detection>> getAllDetections({int limit = 100}) async {
    try {
      final snapshot = await _firestore
          .collection('detections')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();
      
      return snapshot.docs
          .map((doc) => Detection.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('❌ Error fetching all detections: $e');
      return [];
    }
  }

  // Get detections by date range
  Future<List<Detection>> getDetectionsByDateRange(DateTime start, DateTime end) async {
    try {
      final snapshot = await _firestore
          .collection('detections')
          .where('timestamp', isGreaterThanOrEqualTo: start)
          .where('timestamp', isLessThanOrEqualTo: end)
          .orderBy('timestamp', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => Detection.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('❌ Error fetching detections by date: $e');
      return [];
    }
  }
}