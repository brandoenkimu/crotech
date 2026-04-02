import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/detection_viewmodel.dart';
import '../../data/models/detection_model.dart';
import '../../data/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedTab = 0;
  bool _isGoogleUser = false;
  final AuthService _authService = AuthService();
  
  // Lists for different tabs
  List<Detection> _myScans = [];
  List<Detection> _savedDetections = [];
  List<Detection> _likedDetections = [];

  @override
  void initState() {
    super.initState();
    _checkIfGoogleUser();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authVM = context.read<AuthViewModel>();
      if (authVM.currentUser != null) {
        debugPrint('📱 Loading detections for user: ${authVM.currentUser!.uid}');
        context.read<DetectionViewModel>().listenToUserDetections(
              authVM.currentUser!.uid,
            );
        _loadSavedAndLikedDetections();
      } else {
        debugPrint('⚠️ No user logged in, cannot load detections');
      }
    });
  }

  Future<void> _loadSavedAndLikedDetections() async {
    final detectionVM = context.read<DetectionViewModel>();
    final currentUser = context.read<AuthViewModel>().currentUser;
    
    if (currentUser == null) return;
    
    // Load liked detections from the public feed
    final allDetections = detectionVM.publicFeed;
    
    setState(() {
      _likedDetections = allDetections.where((d) => 
        d.likedBy.contains(currentUser.uid)
      ).toList();
      
      // For saved detections, you'd have a separate saved collection
      // For now, use liked detections as saved
      _savedDetections = _likedDetections;
    });
  }

  Future<void> _checkIfGoogleUser() async {
    final auth = _authService;
    final user = auth.currentUser;
    if (user != null) {
      for (final userInfo in user.providerData) {
        if (userInfo.providerId == 'google.com') {
          if (mounted) {
            setState(() {
              _isGoogleUser = true;
            });
            debugPrint('✅ User signed in with Google');
          }
          break;
        }
      }
    }
  }

  Future<void> _refreshScans() async {
    debugPrint('🔄 Refreshing scans...');
    final authVM = context.read<AuthViewModel>();
    if (authVM.currentUser != null) {
      final detectionVM = context.read<DetectionViewModel>();
      await detectionVM.loadUserDetections();
      await _loadSavedAndLikedDetections();
      debugPrint('✅ Scans refreshed, found ${detectionVM.userDetections.length} detections');
    } else {
      debugPrint('⚠️ Cannot refresh: No user logged in');
    }
  }

  Future<void> _sendVerificationEmail() async {
    if (_isGoogleUser) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google accounts are automatically verified.'),
            backgroundColor: Colors.green,
          ),
        );
      }
      return;
    }
    
    try {
      await _authService.resendVerificationEmail();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification email sent!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Helper widget to display images (local or network)
  Widget _buildImageWidget(Detection detection, double width, double height) {
    // Check if local image exists
    if (detection.hasLocalImage && detection.imageFile != null) {
      try {
        if (detection.imageFile!.existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              detection.imageFile!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildPlaceholderImage(width, height),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error loading local image: $e');
      }
    }
    
    // Check if network image exists
    if (detection.hasNetworkImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: detection.imageURL,
          width: width,
          height: height,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            width: width,
            height: height,
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (_, __, ___) => _buildPlaceholderImage(width, height),
        ),
      );
    }
    
    // Fallback placeholder
    return _buildPlaceholderImage(width, height);
  }

  Widget _buildPlaceholderImage(double width, double height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.image, size: 30, color: Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);
    final detectionVM = Provider.of<DetectionViewModel>(context);
    final user = authVM.currentUser;

    // Update lists when data changes
    if (user != null) {
      _myScans = detectionVM.userDetections;
      _likedDetections = detectionVM.publicFeed.where((d) => 
        d.likedBy.contains(user.uid)
      ).toList();
      
      debugPrint('📊 Profile screen: ${_myScans.length} my scans, ${_likedDetections.length} liked detections');
    }

    return Scaffold(
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                // Premium profile header
                SliverAppBar(
                  expandedHeight: 240,
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.green.shade800,
                            Colors.green.shade600,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Spacer(),
                            CircleAvatar(
                              radius: 50,
                              backgroundImage: user.photoURL != null
                                  ? NetworkImage(user.photoURL!)
                                  : null,
                              child: user.photoURL == null
                                  ? Text(
                                      user.username[0].toUpperCase(),
                                      style: const TextStyle(fontSize: 32),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user.displayName ?? user.username,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '@${user.username}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                // Email verification status
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: user.isEmailVerified
                                        ? Colors.green.withOpacity(0.2)
                                        : Colors.orange.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        user.isEmailVerified
                                            ? Icons.verified
                                            : Icons.warning,
                                        size: 14,
                                        color: user.isEmailVerified
                                            ? Colors.green.shade200
                                            : Colors.orange.shade200,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        user.isEmailVerified
                                            ? 'Verified'
                                            : 'Not Verified',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: user.isEmailVerified
                                              ? Colors.green.shade200
                                              : Colors.orange.shade200,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Google account badge
                                if (_isGoogleUser)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.g_mobiledata,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Google Account',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.blue.shade200,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                // Total scans badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${_myScans.length} scans',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Resend verification button (if not verified and not Google user)
                            if (!user.isEmailVerified && !_isGoogleUser)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: TextButton(
                                  onPressed: _sendVerificationEmail,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor: Colors.orange.withOpacity(0.3),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: const Text(
                                    'Resend Verification Email',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white),
                      onPressed: () => context.push('/settings'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: () => _confirmLogout(context),
                    ),
                  ],
                ),

                // Stats row
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatItem(
                          '${user.followers.length}',
                          'Followers',
                          Icons.people,
                        ),
                        _buildStatItem(
                          '${user.following.length}',
                          'Following',
                          Icons.person_add,
                        ),
                        _buildStatItem(
                          '${_myScans.length}',
                          'Detections',
                          Icons.agriculture,
                        ),
                      ],
                    ),
                  ),
                ),

                // Tab bar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverTabBarDelegate(
                    child: Container(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: Row(
                        children: [
                          _buildTab('My Scans', 0),
                          _buildTab('Saved', 1),
                          _buildTab('Liked', 2),
                        ],
                      ),
                    ),
                  ),
                ),

                // Content based on selected tab
                SliverFillRemaining(
                  child: RefreshIndicator(
                    onRefresh: _refreshScans,
                    child: _getTabContent(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _getTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildScansList(_myScans, 'my scans');
      case 1:
        return _buildScansList(_savedDetections, 'saved');
      case 2:
        return _buildScansList(_likedDetections, 'liked');
      default:
        return _buildPlaceholder();
    }
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.green, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildTab(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? Colors.green : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.green : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScansList(List<Detection> detections, String tabName) {
    if (detections.isEmpty) {
      String message = '';
      String buttonText = '';
      switch (tabName) {
        case 'my scans':
          message = 'No scans yet. Start scanning crops to see them here.';
          buttonText = 'Scan Now';
          break;
        case 'saved':
          message = 'No saved detections. Save interesting detections to see them here.';
          buttonText = 'Browse Feed';
          break;
        case 'liked':
          message = 'No liked detections yet. Like detections to see them here.';
          buttonText = 'Browse Feed';
          break;
      }
      
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.agriculture, size: 80, color: Colors.green[200]),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Start exploring to build your collection!',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                if (buttonText == 'Scan Now') {
                  context.push('/camera');
                } else {
                  context.push('/');
                }
              },
              icon: Icon(buttonText == 'Scan Now' ? Icons.camera_alt : Icons.explore),
              label: Text(buttonText),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      );
    }

    debugPrint('📋 Displaying ${detections.length} detections in $tabName tab');

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: detections.length,
      itemBuilder: (context, index) {
        final detection = detections[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              context.read<DetectionViewModel>().selectDetection(detection);
              context.push('/detection-detail');
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Image with local file support
                  _buildImageWidget(detection, 70, 70),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detection.diseaseName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              detection.cropIcon,
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              detection.cropType ?? 'Unknown',
                              style: const TextStyle(fontSize: 12, color: Colors.green),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              detection.formattedDate,
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: detection.confidence,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation(
                            detection.confidenceColor,
                          ),
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          detection.confidencePercentage,
                          style: TextStyle(
                            fontSize: 11,
                            color: detection.confidenceColor,
                          ),
                        ),
                        if (detection.severityLevel != 'Low')
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: detection.severityColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Severity: ${detection.severityLevel}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: detection.severityColor,
                                ),
                              ),
                            ),
                          ),
                        if (detection.userId != context.read<AuthViewModel>().currentUser?.uid && tabName == 'liked')
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'by ${detection.username}',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[500],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'Coming Soon',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'This feature will be available in a future update',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await authVM.signOut();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.8) return Colors.green;
    if (confidence >= 0.5) return Colors.orange;
    return Colors.red;
  }
}

// Helper delegate for pinned tab bar
class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SliverTabBarDelegate({required this.child});

  @override
  double get minExtent => 50;
  @override
  double get maxExtent => 50;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _SliverTabBarDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}