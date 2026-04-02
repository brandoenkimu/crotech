import 'package:flutter/material.dart';
import '../../data/services/history_service.dart';
import '../../data/models/history_model.dart';

class HistoryViewModel extends ChangeNotifier {
  final HistoryService _historyService = HistoryService();
  List<DetectionHistory> _detections = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String _selectedCrop = 'All';

  List<DetectionHistory> get detections {
    List<DetectionHistory> filtered = _detections;
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((d) =>
          d.diseaseName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.cropType.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    // Apply crop filter
    if (_selectedCrop != 'All') {
      filtered = filtered.where((d) => d.cropType == _selectedCrop).toList();
    }
    return filtered;
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalCount => _detections.length;
  String get selectedCrop => _selectedCrop;

  Future<void> loadHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _historyService.initialize();
      _detections = _historyService.getAllDetections();
    } catch (e) {
      _errorMessage = 'Failed to load history: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void search(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void filterByCrop(String crop) {
    _selectedCrop = crop;
    notifyListeners();
  }

  Future<void> addDetection(DetectionHistory detection) async {
    try {
      await _historyService.addDetection(detection);
      await loadHistory(); // Reload to get updated list
    } catch (e) {
      _errorMessage = 'Failed to save detection: $e';
      notifyListeners();
    }
  }

  Future<void> deleteDetection(DetectionHistory detection) async {
    try {
      await _historyService.deleteDetection(detection);
      _detections.remove(detection);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete: $e';
      notifyListeners();
    }
  }

  Future<void> clearAllHistory() async {
    try {
      await _historyService.clearHistory();
      _detections.clear();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to clear history: $e';
      notifyListeners();
    }
  }

  Map<String, int> getStatistics() {
    return _historyService.getDiseaseStatistics();
  }
}