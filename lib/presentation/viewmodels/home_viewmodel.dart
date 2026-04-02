import 'package:flutter/material.dart';

class HomeViewModel extends ChangeNotifier {
  String _welcomeMessage = "Welcome to CROPTECH";
  bool _isLoading = false;

  // Crop data for the grid – matches the four crops we support
  final List<Map<String, String>> crops = const [
    {'name': 'Tomato', 'image': 'assets/images/tomato.jpg'},
    {'name': 'Potato', 'image': 'assets/images/potato.jpg'},
    {'name': 'Maize', 'image': 'assets/images/maize.jpg'},
    {'name': 'Apple', 'image': 'assets/images/apple.jpg'},
  ];

  // Agricultural research images to display on the home screen
  final List<String> researchImages = const [
    'assets/images/farmer_field.jpg',
    'assets/images/scientist_plant.jpg',
    'assets/images/research_lab.jpg',
    'assets/images/crop_health.jpg',
  ];

  String get welcomeMessage => _welcomeMessage;
  bool get isLoading => _isLoading;

  void updateMessage(String message) {
    _welcomeMessage = message;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}