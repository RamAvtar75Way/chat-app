
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';
import '../home/chat_list_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  File? _imageFile;
  bool _isLoading = false;
  final UserService _userService = UserService();

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 50, // Compress image
      maxWidth: 512,    // Limit dimensions
      maxHeight: 512,
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Allow saving without image if user wants
    // if (_imageFile == null) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('Please upload a profile photo')),
    //   );
    //   return;
    // }

    setState(() => _isLoading = true);
    debugPrint('Starting profile save...');

    try {
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      if (user == null) throw Exception('No user found');
      debugPrint('User found: ${user.uid}');

      // Convert image to Base64 if selected
      String? imageUrl;
      if (_imageFile != null) {
        debugPrint('Encoding image...');
        final bytes = await _imageFile!.readAsBytes();
        imageUrl = base64Encode(bytes);
        debugPrint('Image encoded. Length: ${imageUrl.length}');
      }

      // Save user data
      final userModel = UserModel(
        uid: user.uid,
        email: user.email!,
        name: _nameController.text.trim(),
        photoUrl: imageUrl,
        bio: _bioController.text.trim(),
        isOnline: true,
        lastSeen: DateTime.now(),
      );

      debugPrint('Saving user to Firestore...');
      try {
        await _userService.saveUser(userModel).timeout(const Duration(seconds: 5));
        debugPrint('User saved successfully.');
      } catch (e) {
        if (e is TimeoutException) {
          debugPrint('Firestore write timed out. Proceeding optimistically.');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Network slow. Saving profile in background...')),
            );
          }
        } else {
          rethrow;
        }
      }

      if (mounted) {
        debugPrint('Navigating to ChatListScreen...');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ChatListScreen()),
        );
      }
    } catch (e) {
        debugPrint('Error saving profile: $e');
        if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error saving profile: $e')),
            );
        }
    } finally {
        if (mounted) {
             setState(() => _isLoading = false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: _imageFile != null ? FileImage(_imageFile!) : null,
                  child: _imageFile == null
                      ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey)
                      : null,
                ),
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Display Name'),
                validator: (val) => val!.isEmpty ? 'Enter a name' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bioController,
                decoration: const InputDecoration(labelText: 'Bio (Optional)'),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Complete Setup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
