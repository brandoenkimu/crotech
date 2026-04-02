import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../viewmodels/detection_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/home_viewmodel.dart';
import '../../data/models/detection_model.dart';

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Detection> _searchResults = [];
  bool _isSearching = false;
  String _selectedCrop = 'All';
  final List<String> _cropFilters = ['All', 'Tomato', 'Potato', 'Maize', 'Apple'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DetectionViewModel>().listenToPublicFeed();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);
    final detectionVM = Provider.of<DetectionViewModel>(context);
    final homeVM = Provider.of<HomeViewModel>(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Premium SliverAppBar with gradient and search
          SliverAppBar(
            expandedHeight: 220,
            floating: true,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              title: null,
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.green.shade800,
                      Colors.green.shade500,
                      Colors.green.shade300,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'AI-Powered\nCropTech',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Detect diseases instantly • Share with farmers',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(_isSearching ? Icons.close : Icons.search,
                    color: Colors.white),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchController.clear();
                      _searchResults = [];
                    }
                  });
                },
              ),
              if (authVM.isAuthenticated)
                IconButton(
                  icon: const Icon(Icons.person, color: Colors.white),
                  onPressed: () => context.push('/profile'),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(50),
              child: _isSearching
                  ? const SizedBox()
                  : _buildCropFilterChips(),
            ),
          ),

          // Search results or main content
          if (_isSearching)
            SliverToBoxAdapter(child: _buildSearchResults())
          else
            SliverList(
              delegate: SliverChildListDelegate([
                _buildResearchImages(homeVM.researchImages),
                const SizedBox(height: 24),
                _buildCropGrid(homeVM.crops),
                const SizedBox(height: 16),
                _buildFeedHeader(),
                _buildFeed(detectionVM),
                const SizedBox(height: 80),
              ]),
            ),
        ],
      ),
      floatingActionButton: authVM.isAuthenticated
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/camera'),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Scan Crop'),
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            )
          : null,
    );
  }

  // Helper widget to display images (local or network)
  Widget _buildDetectionImage(Detection detection, double height) {
    // Check if local image exists
    if (detection.hasLocalImage && detection.imageFile != null) {
      try {
        if (detection.imageFile!.existsSync()) {
          return Hero(
            tag: 'detection_image_${detection.id}',
            child: Image.file(
              detection.imageFile!,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildPlaceholderImage(height),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error loading local image: $e');
      }
    }
    
    // Check if network image exists
    if (detection.hasNetworkImage) {
      return Hero(
        tag: 'detection_image_${detection.id}',
        child: CachedNetworkImage(
          imageUrl: detection.imageURL,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            height: height,
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (_, __, ___) => _buildPlaceholderImage(height),
        ),
      );
    }
    
    // Fallback placeholder
    return _buildPlaceholderImage(height);
  }

  Widget _buildPlaceholderImage(double height) {
    return Container(
      height: height,
      color: Colors.grey[300],
      child: const Center(child: Icon(Icons.image, size: 50)),
    );
  }

  // Research images as a horizontal carousel with overlays
  Widget _buildResearchImages(List<String> images) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Agricultural Research',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: images.length,
            itemBuilder: (context, index) {
              return Container(
                width: 260,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  image: DecorationImage(
                    image: AssetImage(images[index]),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  alignment: Alignment.bottomLeft,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Research ${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Crop grid with 2 columns and modern cards
  Widget _buildCropGrid(List<Map<String, String>> crops) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Select a Crop',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.9,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: crops.length,
          itemBuilder: (context, index) {
            final crop = crops[index];
            return GestureDetector(
              onTap: () => context.push('/crop-detail/${crop['name']}'),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          crop['image']!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.green.shade100,
                            child: const Icon(Icons.agriculture, size: 50),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        crop['name']!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeedHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Community Feed',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          TextButton(
            onPressed: () => setState(() => _selectedCrop = 'All'),
            child: const Text('Show All'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeed(DetectionViewModel detectionVM) {
    if (detectionVM.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    List<Detection> filteredFeed = detectionVM.publicFeed;
    if (_selectedCrop != 'All') {
      filteredFeed = filteredFeed.where((d) => d.cropType == _selectedCrop).toList();
    }

    if (filteredFeed.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.agriculture, size: 80, color: Colors.green.shade200),
              const SizedBox(height: 16),
              const Text(
                'No detections yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _selectedCrop == 'All'
                    ? 'Be the first to scan and share!'
                    : 'No $_selectedCrop detections found',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => context.push('/camera'),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Scan Now'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: filteredFeed.length,
      itemBuilder: (context, index) {
        final detection = filteredFeed[index];
        return _buildDetectionCard(
          detection,
          detectionVM,
          key: ValueKey(detection.id),
        );
      },
    );
  }

  Widget _buildCropFilterChips() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _cropFilters.length,
        itemBuilder: (context, index) {
          final crop = _cropFilters[index];
          final isSelected = _selectedCrop == crop;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(crop),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedCrop = crop),
              backgroundColor: Colors.grey.shade100,
              selectedColor: Colors.green.shade100,
              checkmarkColor: Colors.green,
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty && _searchController.text.length > 2) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No results found for "${_searchController.text}"',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final detection = _searchResults[index];
        return _buildDetectionCard(
          detection,
          Provider.of<DetectionViewModel>(context, listen: false),
          key: ValueKey(detection.id),
        );
      },
    );
  }

  // Premium detection card with unique key and local image support
  Widget _buildDetectionCard(Detection detection, DetectionViewModel viewModel, {Key? key}) {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);

    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User info row
          ListTile(
            leading: CircleAvatar(
              backgroundImage: detection.userPhotoURL != null
                  ? CachedNetworkImageProvider(detection.userPhotoURL!)
                  : null,
              child: detection.userPhotoURL == null
                  ? Text(detection.username[0].toUpperCase())
                  : null,
            ),
            title: Text(
              detection.username,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(detection.formattedDate),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showOptions(context, detection),
            ),
          ),
          // Crop type badge
          if (detection.cropType != null && detection.cropType!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Chip(
                avatar: const Icon(Icons.agriculture, size: 14),
                label: Text(detection.cropType!),
                backgroundColor: Colors.green.shade50,
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
              ),
            ),
          // Image with local support
          GestureDetector(
            onTap: () {
              viewModel.selectDetection(detection);
              context.push('/detection-detail');
            },
            child: _buildDetectionImage(detection, 280),
          ),
          // Content area
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Confidence and tags
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getConfidenceColor(detection.confidence)
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getConfidenceColor(detection.confidence),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.health_and_safety,
                            size: 16,
                            color: _getConfidenceColor(detection.confidence),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${(detection.confidence * 100).toStringAsFixed(1)}% Match',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _getConfidenceColor(detection.confidence),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (detection.tags.isNotEmpty)
                      ...detection.tags.take(2).map(
                        (tag) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '#$tag',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // Disease name
                Text(
                  detection.diseaseName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (detection.notes != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    detection.notes!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 12),
                // Action buttons
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        detection.likedBy.contains(authVM.currentUser?.uid)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: detection.likedBy.contains(authVM.currentUser?.uid)
                            ? Colors.red
                            : null,
                      ),
                      onPressed: () => viewModel.toggleLike(detection.id),
                    ),
                    Text('${detection.likes}'),
                    const SizedBox(width: 16),
                    IconButton(
                      icon: const Icon(Icons.comment_outlined),
                      onPressed: () {
                        viewModel.selectDetection(detection);
                        context.push('/comments/${detection.id}');
                      },
                    ),
                    Text('${detection.comments}'),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: () => _shareDetection(detection),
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

  // Options bottom sheet
  void _showOptions(BuildContext context, Detection detection) {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('View Details'),
              onTap: () {
                Navigator.pop(context);
                context.read<DetectionViewModel>().selectDetection(detection);
                context.push('/detection-detail');
              },
            ),
            if (authVM.currentUser?.uid == detection.userId) ...[
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(context, detection);
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.report, color: Colors.orange),
              title: const Text('Report'),
              onTap: () {
                Navigator.pop(context);
                _reportDetection(context, detection);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Detection detection) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Detection'),
        content: const Text('Are you sure you want to delete this detection?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final success = await context.read<DetectionViewModel>()
          .deleteDetection(detection.id, detection.imageURL);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Detection deleted')),
        );
      }
    }
  }

  void _reportDetection(BuildContext context, Detection detection) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Detection'),
        content: const Text('Thank you for your report. Our team will review this content.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _shareDetection(Detection detection) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sharing feature coming soon')),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.8) return Colors.green;
    if (confidence >= 0.5) return Colors.orange;
    return Colors.red;
  }
}