import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Detection {
  final String id;
  final String userId;
  final String username;
  final String? userPhotoURL;
  final String diseaseName;
  final double confidence;
  final String imageURL;
  final String? localImagePath;
  final Map<String, dynamic>? diseaseDetails;
  final DateTime timestamp;
  final String? notes;
  final LocationInfo? location;
  final int likes;
  final List<String> likedBy;
  final int comments;
  final bool isPublic;
  final List<String> tags;
  final String? cropType;

  Detection({
    required this.id,
    required this.userId,
    required this.username,
    this.userPhotoURL,
    required this.diseaseName,
    required this.confidence,
    required this.imageURL,
    this.localImagePath,
    this.diseaseDetails,
    required this.timestamp,
    this.notes,
    this.location,
    this.likes = 0,
    this.likedBy = const [],
    this.comments = 0,
    this.isPublic = true,
    this.tags = const [],
    this.cropType,
  });

  // Check if local image exists and is accessible
  bool get hasLocalImage {
    if (localImagePath == null || localImagePath!.isEmpty) return false;
    try {
      return File(localImagePath!).existsSync();
    } catch (e) {
      return false;
    }
  }

  // Get image file
  File? get imageFile {
    if (hasLocalImage) {
      return File(localImagePath!);
    }
    return null;
  }

  // Get display image source (prefer local, fallback to network)
  String get displayImageUrl {
    if (hasLocalImage) {
      return localImagePath!;
    }
    return imageURL;
  }

  // Check if network image exists
  bool get hasNetworkImage => imageURL.isNotEmpty;

  // Get appropriate image provider for widget
  ImageProvider? get imageProvider {
    if (hasLocalImage) {
      return FileImage(File(localImagePath!));
    } else if (hasNetworkImage) {
      return NetworkImage(imageURL);
    }
    return null;
  }

  factory Detection.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Detection(
      id: doc.id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'Anonymous',
      userPhotoURL: data['userPhotoURL'],
      diseaseName: data['diseaseName'] ?? 'Unknown',
      confidence: (data['confidence'] ?? 0).toDouble(),
      imageURL: data['imageURL'] ?? '',
      localImagePath: data['localImagePath'],
      diseaseDetails: data['diseaseDetails'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      notes: data['notes'],
      location: data['location'] != null
          ? LocationInfo.fromMap(data['location'])
          : null,
      likes: data['likes'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      comments: data['comments'] ?? 0,
      isPublic: data['isPublic'] ?? true,
      tags: List<String>.from(data['tags'] ?? []),
      cropType: data['cropType'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'username': username,
      'userPhotoURL': userPhotoURL,
      'diseaseName': diseaseName,
      'confidence': confidence,
      'imageURL': imageURL,
      'localImagePath': localImagePath,
      'diseaseDetails': diseaseDetails,
      'timestamp': Timestamp.fromDate(timestamp),
      'notes': notes,
      'location': location?.toMap(),
      'likes': likes,
      'likedBy': likedBy,
      'comments': comments,
      'isPublic': isPublic,
      'tags': tags,
      'cropType': cropType,
    };
  }

  String get formattedDate {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  String get confidencePercentage => '${(confidence * 100).toStringAsFixed(1)}%';

  Color get confidenceColor {
    if (confidence >= 0.8) return Colors.green;
    if (confidence >= 0.5) return Colors.orange;
    return Colors.red;
  }

  String get severityLevel {
    if (diseaseDetails != null && diseaseDetails!.containsKey('severity')) {
      return diseaseDetails!['severity'];
    }
    if (confidence >= 0.8) return 'High';
    if (confidence >= 0.5) return 'Medium';
    return 'Low';
  }

  Color get severityColor {
    switch (severityLevel.toLowerCase()) {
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

  bool get isHealthy => diseaseName.toLowerCase().contains('healthy');

  String get cropIcon {
    switch (cropType?.toLowerCase()) {
      case 'tomato':
        return '🍅';
      case 'potato':
        return '🥔';
      case 'maize':
      case 'corn':
        return '🌽';
      case 'apple':
        return '🍎';
      default:
        return '🌱';
    }
  }

  @override
  String toString() {
    return 'Detection(id: $id, disease: $diseaseName, crop: $cropType, confidence: $confidencePercentage)';
  }
}

class LocationInfo {
  final double latitude;
  final double longitude;
  final String? address;
  final String? city;
  final String? country;

  LocationInfo({
    required this.latitude,
    required this.longitude,
    this.address,
    this.city,
    this.country,
  });

  factory LocationInfo.fromMap(Map<String, dynamic> map) {
    return LocationInfo(
      latitude: map['latitude'] ?? 0.0,
      longitude: map['longitude'] ?? 0.0,
      address: map['address'],
      city: map['city'],
      country: map['country'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'city': city,
      'country': country,
    };
  }

  String get formattedCoordinates => '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

  String get formattedAddress {
    if (address != null && address!.isNotEmpty) return address!;
    if (city != null && country != null) return '$city, $country';
    if (city != null) return city!;
    if (country != null) return country!;
    return formattedCoordinates;
  }

  bool get hasLocation => latitude != 0.0 || longitude != 0.0;
}

// Disease model for disease information
class Disease {
  final String name;
  final String cropType;
  final String description;
  final List<String> causes;
  final List<String> organicTreatments;
  final List<String> chemicalTreatments;
  final List<String> preventionTips;
  final String imageUrl;
  final String? severity;
  final String? recommendation;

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
  final String cropType;

  PredictionResult({
    required this.diseaseName,
    required this.confidence,
    this.diseaseDetails,
    required this.cropType,
  });
}