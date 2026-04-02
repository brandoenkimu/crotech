import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../../data/services/auth_service.dart';
import '../../data/models/user_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _displayNameController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _isGoogleUser = false;
  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthViewModel>(context, listen: false).currentUser;
    _displayNameController.text = user?.displayName ?? '';
    _phoneNumberController.text = user?.phoneNumber ?? '';
    _selectedDate = user?.dateOfBirth;
    
    _checkIfGoogleUser();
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
          }
          break;
        }
      }
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      final authVM = Provider.of<AuthViewModel>(context, listen: false);
      final currentUser = authVM.currentUser;
      if (currentUser == null) return;

      final updatedUser = currentUser.copyWith(
        displayName: _displayNameController.text.trim().isNotEmpty
            ? _displayNameController.text.trim()
            : null,
        phoneNumber: _phoneNumberController.text.trim().isNotEmpty
            ? _phoneNumberController.text.trim()
            : null,
      );
      
      final userWithDate = AppUser(
        uid: updatedUser.uid,
        email: updatedUser.email,
        username: updatedUser.username,
        displayName: updatedUser.displayName,
        phoneNumber: updatedUser.phoneNumber,
        dateOfBirth: _selectedDate,
        photoURL: updatedUser.photoURL,
        isEmailVerified: updatedUser.isEmailVerified,
        createdAt: updatedUser.createdAt,
        lastLoginAt: updatedUser.lastLoginAt,
        followers: updatedUser.followers,
        following: updatedUser.following,
        totalDetections: updatedUser.totalDetections,
        settings: updatedUser.settings,
      );

      await _authService.updateUserProfile(userWithDate);
      
      if (mounted) {
        await authVM.refreshUser();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeProfilePicture() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      if (mounted) setState(() => _isLoading = true);
      try {
        final file = File(image.path);
        final photoURL = await _authService.uploadProfilePicture(file);
        final authVM = Provider.of<AuthViewModel>(context, listen: false);
        final currentUser = authVM.currentUser;
        if (currentUser != null) {
          final updatedUser = currentUser.copyWith(
            photoURL: photoURL,
          );
          await _authService.updateUserProfile(updatedUser);
          if (mounted) {
            await authVM.refreshUser();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile picture updated!'), backgroundColor: Colors.green),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendPasswordResetEmail() async {
    if (_isGoogleUser) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google users manage passwords through Google account.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    
    final user = Provider.of<AuthViewModel>(context, listen: false).currentUser;
    if (user == null) return;
    try {
      await _authService.sendPasswordResetEmail(user.email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent!'), backgroundColor: Colors.green),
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

  Future<void> _searchUsers(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    
    try {
      final currentUser = Provider.of<AuthViewModel>(context, listen: false).currentUser;
      if (currentUser == null) return;
      
      // Search by username or display name
      final usernameQuery = await _firestore
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: query.toLowerCase())
          .where('username', isLessThanOrEqualTo: query.toLowerCase() + '\uf8ff')
          .limit(20)
          .get();
      
      final displayNameQuery = await _firestore
          .collection('users')
          .where('displayName', isGreaterThanOrEqualTo: query)
          .where('displayName', isLessThanOrEqualTo: query + '\uf8ff')
          .limit(20)
          .get();
      
      // Combine and deduplicate results
      final Map<String, Map<String, dynamic>> usersMap = {};
      
      for (var doc in usernameQuery.docs) {
        if (doc.id != currentUser.uid) {
          usersMap[doc.id] = {
            'uid': doc.id,
            'username': doc.data()['username'],
            'displayName': doc.data()['displayName'],
            'photoURL': doc.data()['photoURL'],
            'following': currentUser.following.contains(doc.id),
          };
        }
      }
      
      for (var doc in displayNameQuery.docs) {
        if (doc.id != currentUser.uid && !usersMap.containsKey(doc.id)) {
          usersMap[doc.id] = {
            'uid': doc.id,
            'username': doc.data()['username'],
            'displayName': doc.data()['displayName'],
            'photoURL': doc.data()['photoURL'],
            'following': currentUser.following.contains(doc.id),
          };
        }
      }
      
      setState(() {
        _searchResults = usersMap.values.toList();
        _isSearching = false;
      });
    } catch (e) {
      debugPrint('Search error: $e');
      setState(() => _isSearching = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _followUser(String userId) async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final currentUser = authVM.currentUser;
    if (currentUser == null) return;
    
    try {
      await _authService.followUser(currentUser.uid, userId);
      await authVM.refreshUser();
      
      // Update search results with new follow status
      setState(() {
        final index = _searchResults.indexWhere((u) => u['uid'] == userId);
        if (index != -1) {
          _searchResults[index]['following'] = true;
        }
        // Keep the search results displayed
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User followed!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to follow: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _unfollowUser(String userId) async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    final currentUser = authVM.currentUser;
    if (currentUser == null) return;
    
    try {
      await _authService.unfollowUser(currentUser.uid, userId);
      await authVM.refreshUser();
      
      // Update search results with new follow status
      setState(() {
        final index = _searchResults.indexWhere((u) => u['uid'] == userId);
        if (index != -1) {
          _searchResults[index]['following'] = false;
        }
        // Keep the search results displayed
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User unfollowed!'), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to unfollow: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthViewModel>(context).currentUser;
    final isEmailVerified = user?.isEmailVerified ?? false;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile picture
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundImage: user?.photoURL != null
                      ? NetworkImage(user!.photoURL!)
                      : null,
                  child: user?.photoURL == null
                      ? Text(user?.username[0].toUpperCase() ?? '?',
                          style: const TextStyle(fontSize: 48))
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Theme.of(context).primaryColor,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: _changeProfilePicture,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Email (read-only)
          Card(
            elevation: 0,
            color: Colors.grey[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Email Address',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? '',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isEmailVerified 
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isEmailVerified ? Icons.verified : Icons.warning,
                              size: 14,
                              color: isEmailVerified ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isEmailVerified ? 'Verified' : 'Not Verified',
                              style: TextStyle(
                                fontSize: 12,
                                color: isEmailVerified ? Colors.green : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isEmailVerified && !_isGoogleUser) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _sendVerificationEmail,
                          child: const Text('Resend'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Username (read-only)
          Card(
            elevation: 0,
            color: Colors.grey[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Username',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.username ?? '',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Display Name
          TextField(
            controller: _displayNameController,
            decoration: const InputDecoration(
              labelText: 'Display Name',
              hintText: 'Enter your full name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.badge),
            ),
          ),
          const SizedBox(height: 16),

          // Phone Number
          TextField(
            controller: _phoneNumberController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: 'Enter your phone number',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.phone),
            ),
          ),
          const SizedBox(height: 16),

          // Date of Birth
          InkWell(
            onTap: _selectDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date of Birth',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.cake),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedDate == null
                        ? 'Select your date of birth'
                        : DateFormat('MMM dd, yyyy').format(_selectedDate!),
                    style: TextStyle(
                      color: _selectedDate == null ? Colors.grey : Colors.black,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Update Profile Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _updateProfile,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update Profile', style: TextStyle(fontSize: 16)),
            ),
          ),
          const Divider(height: 32),

          // Find Friends Section
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Find Friends',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by username or name...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _searchUsers('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (value) {
              _searchUsers(value);
            },
          ),
          const SizedBox(height: 12),
          
          // Search Results - Always shows if there are results
          if (_isSearching)
            const Center(child: CircularProgressIndicator())
          else if (_searchResults.isNotEmpty)
            Column(
              children: [
                ..._searchResults.map((userResult) => ListTile(
                  leading: CircleAvatar(
                    backgroundImage: userResult['photoURL'] != null
                        ? NetworkImage(userResult['photoURL'])
                        : null,
                    child: userResult['photoURL'] == null
                        ? Text(userResult['username'][0].toUpperCase())
                        : null,
                  ),
                  title: Text(
                    userResult['displayName'] ?? userResult['username'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('@${userResult['username']}'),
                  trailing: ElevatedButton(
                    onPressed: userResult['following']
                        ? () => _unfollowUser(userResult['uid'])
                        : () => _followUser(userResult['uid']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: userResult['following']
                          ? Colors.grey
                          : Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      userResult['following'] ? 'Following' : 'Follow',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                )),
                // Show "Load More" button if needed
                if (_searchResults.length >= 20)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextButton(
                      onPressed: () {
                        // Implement load more functionality
                      },
                      child: const Text('Load More'),
                    ),
                  ),
              ],
            )
          else if (_searchController.text.isNotEmpty && !_isSearching)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text('No users found'),
              ),
            ),
          
          const Divider(height: 32),

          // Account Security Section
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Account Security',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          
          // Change Password
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Change Password'),
            subtitle: Text(
              _isGoogleUser 
                  ? 'Google users manage passwords through Google account'
                  : 'We will send a password reset email',
            ),
            onTap: _sendPasswordResetEmail,
            enabled: !_isGoogleUser,
          ),
          
          // Email Verification
          if (!isEmailVerified && !_isGoogleUser)
            ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Verify Email'),
              subtitle: const Text('Send verification email to confirm your account'),
              onTap: _sendVerificationEmail,
            ),
          
          const Divider(height: 32),

          // Social Section
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Social',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          
          // Manage Following
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Manage Following'),
            subtitle: Text('You follow ${user?.following.length ?? 0} users'),
            onTap: () => context.push('/following'),
          ),
          
          const Divider(height: 32),

          // Account Info
          if (_isGoogleUser)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Signed in with Google. Password management is handled through your Google account.',
                      style: TextStyle(fontSize: 12, color: Colors.blue[800]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _phoneNumberController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}