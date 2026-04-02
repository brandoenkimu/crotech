import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/detection_model.dart';
import '../../data/models/disease_model.dart' as disease_model;
import '../../data/repositories/disease_repository.dart';
import '../viewmodels/detection_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';

class DetectionDetailScreen extends StatelessWidget {
  const DetectionDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<DetectionViewModel>(context);
    final authVM = Provider.of<AuthViewModel>(context);
    final detection = viewModel.selectedDetection;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detection Details'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: detection != null ? () => _shareDetection(context, detection) : null,
          ),
          if (detection != null && detection.userId == authVM.currentUser?.uid)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _deleteDetection(context, viewModel, detection),
            ),
        ],
      ),
      body: detection == null
          ? _buildLoadingView()
          : _buildDetailView(context, detection, viewModel, authVM),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading detection details...'),
        ],
      ),
    );
  }

  Widget _buildDetailView(
      BuildContext context,
      Detection detection,
      DetectionViewModel viewModel,
      AuthViewModel authVM,
      ) {
    // Fetch the full Disease object from the repository using the disease name.
    disease_model.Disease? disease;
    final diseaseRepo = DiseaseRepository();
    // Try to get by full key: "CropType - DiseaseName"
    String key = detection.diseaseName;
    if (detection.cropType != null && detection.cropType!.isNotEmpty) {
      final diseaseNamePart = detection.diseaseName.split(' - ').last;
      key = '${detection.cropType} - $diseaseNamePart';
    }
    disease = diseaseRepo.getDiseaseByName(key);
    // Fallback: try direct name if key not found
    disease ??= diseaseRepo.getDiseaseByName(detection.diseaseName);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image - support local images
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _buildDetectionImage(detection, 300),
              ),
              // Public/Private indicator
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: detection.isPublic ? Colors.blue : Colors.grey,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        detection.isPublic ? Icons.public : Icons.lock,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        detection.isPublic ? 'Public' : 'Private',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // User Info Row
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: detection.userPhotoURL != null
                    ? CachedNetworkImageProvider(detection.userPhotoURL!)
                    : null,
                child: detection.userPhotoURL == null
                    ? Text(detection.username[0].toUpperCase())
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detection.username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      detection.formattedDate,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Crop Type
          if (detection.cropType != null && detection.cropType!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.agriculture, size: 14, color: Colors.green[700]),
                  const SizedBox(width: 4),
                  Text(
                    detection.cropType!,
                    style: TextStyle(fontSize: 12, color: Colors.green[700]),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Disease Name and Severity
          Row(
            children: [
              Expanded(
                child: Text(
                  detection.diseaseName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (disease?.severity != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(disease!.severity!).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _getSeverityColor(disease.severity!)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber,
                        size: 16,
                        color: _getSeverityColor(disease.severity!),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        disease.severity!,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _getSeverityColor(disease.severity!),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Confidence Score
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getConfidenceColor(detection.confidence).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Confidence: ${(detection.confidence * 100).toStringAsFixed(1)}%',
              style: TextStyle(
                color: _getConfidenceColor(detection.confidence),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Recommendation (if available)
          if (disease?.recommendation != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      disease!.recommendation!,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.blue[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Disease Details (if we have a Disease object)
          if (disease != null) ...[
            _buildDetailSection(context, 'Description', disease.description),
            if (disease.causes.isNotEmpty)
              _buildListSection(context, 'Causes', disease.causes, Icons.warning, Colors.orange),
            if (disease.organicTreatments.isNotEmpty)
              _buildListSection(context, 'Organic Treatments', disease.organicTreatments, Icons.eco, Colors.green),
            if (disease.chemicalTreatments.isNotEmpty)
              _buildListSection(context, 'Chemical Treatments', disease.chemicalTreatments, Icons.science, Colors.blue),
            if (disease.preventionTips.isNotEmpty)
              _buildListSection(context, 'Prevention', disease.preventionTips, Icons.tips_and_updates, Colors.purple),
          ],

          // User Notes
          if (detection.notes != null && detection.notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailSection(context, 'Your Notes', detection.notes!),
          ],

          const SizedBox(height: 16),

          // Tags
          if (detection.tags.isNotEmpty) ...[
            Text(
              'Tags',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: detection.tags.map((tag) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(color: Colors.blue),
                ),
              )).toList(),
            ),
          ],

          const SizedBox(height: 24),

          // Metadata
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Additional Information',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoRow('Detection ID', detection.id),
                _buildInfoRow('Date', _formatDate(detection.timestamp)),
                if (detection.location != null) ...[
                  const Divider(height: 24),
                  Text(
                    'Location',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (detection.location!.address != null)
                    _buildInfoRow('Address', detection.location!.address!),
                  if (detection.location!.city != null)
                    _buildInfoRow('City', detection.location!.city!),
                  if (detection.location!.country != null)
                    _buildInfoRow('Country', detection.location!.country!),
                  _buildInfoRow(
                    'Coordinates',
                    '${detection.location!.latitude.toStringAsFixed(4)}, '
                        '${detection.location!.longitude.toStringAsFixed(4)}',
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Like and Comment buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => viewModel.toggleLike(detection.id),
                  icon: Icon(
                    detection.likedBy.contains(authVM.currentUser?.uid)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: detection.likedBy.contains(authVM.currentUser?.uid)
                        ? Colors.red
                        : null,
                  ),
                  label: Text('${detection.likes} ${detection.likes == 1 ? 'Like' : 'Likes'}'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _navigateToComments(context, detection.id),
                  icon: const Icon(Icons.comment),
                  label: Text('${detection.comments} Comments'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper widget to display images (local or network)
  Widget _buildDetectionImage(Detection detection, double height) {
    // Check if local image exists
    if (detection.hasLocalImage && detection.imageFile != null) {
      try {
        if (detection.imageFile!.existsSync()) {
          return Image.file(
            detection.imageFile!,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: height,
              color: Colors.grey[300],
              child: const Center(child: Icon(Icons.broken_image, size: 50)),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error loading local image: $e');
      }
    }
    
    // Check if network image exists
    if (detection.hasNetworkImage) {
      return CachedNetworkImage(
        imageUrl: detection.imageURL,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          height: height,
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (_, __, ___) => Container(
          height: height,
          color: Colors.grey[300],
          child: const Center(child: Icon(Icons.broken_image, size: 50)),
        ),
      );
    }
    
    // Fallback placeholder
    return Container(
      height: height,
      color: Colors.grey[300],
      child: const Center(child: Icon(Icons.image, size: 50)),
    );
  }

  Widget _buildDetailSection(BuildContext context, String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: const TextStyle(height: 1.5),
        ),
      ],
    );
  }

  Widget _buildListSection(BuildContext context, String title, List<String> items, IconData icon, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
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
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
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

  String _formatDate(DateTime timestamp) {
    return '${timestamp.day}/${timestamp.month}/${timestamp.year} '
        '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}';
  }

  void _shareDetection(BuildContext context, Detection detection) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share functionality coming soon')),
    );
  }

  void _deleteDetection(BuildContext context, DetectionViewModel viewModel, Detection detection) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Detection'),
        content: const Text('Are you sure you want to delete this detection?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await viewModel.deleteDetection(detection.id, detection.imageURL);
      if (success && context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Detection deleted successfully'), backgroundColor: Colors.green),
        );
      }
    }
  }

  void _navigateToComments(BuildContext context, String detectionId) {
    context.pushNamed('comments', pathParameters: {'detectionId': detectionId});
  }
}