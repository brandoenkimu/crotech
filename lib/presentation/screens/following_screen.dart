import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../../data/services/auth_service.dart';

class FollowingScreen extends StatefulWidget {
  const FollowingScreen({super.key});

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _followedUsers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFollowedUsers();
  }

  Future<void> _loadFollowedUsers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final user = Provider.of<AuthViewModel>(context, listen: false).currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    final followedIds = user.following;
    final List<Map<String, dynamic>> users = [];
    for (final id in followedIds) {
      final userDoc = await _authService.getUserData(id);
      if (userDoc != null) {
        users.add({
          'id': userDoc.uid,
          'username': userDoc.username,
          'displayName': userDoc.displayName,
          'photoURL': userDoc.photoURL,
        });
      }
    }
    if (mounted) {
      setState(() {
        _followedUsers = users;
        _isLoading = false;
      });
    }
  }

  Future<void> _unfollow(String userId) async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final currentUser = authVM.currentUser;
    if (currentUser == null) return;
    try {
      await _authService.unfollowUser(currentUser.uid, userId);
      // Refresh the current user data (followers/following lists)
      await authVM.refreshUser();
      // Reload the followed users list
      await _loadFollowedUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unfollowed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Following'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _followedUsers.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _followedUsers.length,
                  itemBuilder: (context, index) {
                    final user = _followedUsers[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 28,
                          backgroundImage: user['photoURL'] != null
                              ? NetworkImage(user['photoURL'])
                              : null,
                          child: user['photoURL'] == null
                              ? Text(
                                  (user['username'][0].toUpperCase()),
                                  style: const TextStyle(fontSize: 20),
                                )
                              : null,
                        ),
                        title: Text(
                          user['displayName'] ?? user['username'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          '@${user['username']}',
                          style: TextStyle(
                            color: Colors.grey[600],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.person_remove,
                            color: Colors.red,
                          ),
                          onPressed: () => _unfollow(user['id']),
                          tooltip: 'Unfollow',
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Not following anyone yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Follow other farmers to see their detections',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.home),
            label: const Text('Go to Home'),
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
}