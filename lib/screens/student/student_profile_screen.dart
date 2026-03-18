import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  Uint8List? _imageBytes;

  @override
  void initState() {
    super.initState();
    _nameController.text = user?.displayName ?? "";
    _emailController.text = user?.email ?? "";

    FirebaseFirestore.instance.collection('users').doc(user!.uid).get().then((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        _phoneController.text = data['phone'] ?? "";
      }
    });
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageBytes = bytes;
      });
    }
  }

  Future<String?> _uploadImage(Uint8List bytes) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('student_pics')
          .child('${user!.uid}.jpg');

      await ref.putData(bytes);
      return await ref.getDownloadURL();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Image upload error: $e")),
        );
      }
      return null;
    }
  }

  Future<void> _updateProfile() async {
    try {
      String? photoURL = user?.photoURL;

      if (_imageBytes != null) {
        photoURL = await _uploadImage(_imageBytes!);
      }

      await user?.updateDisplayName(_nameController.text.trim());
      if (photoURL != null && photoURL.isNotEmpty) {
        await user?.updatePhotoURL(photoURL);
      }

      await FirebaseFirestore.instance.collection('users').doc(user!.uid).set({
        'name': _nameController.text.trim(),
        'email': user?.email,
        'phone': _phoneController.text.trim(),
        'photoURL': photoURL ?? "",
        'role': "student", // এখানে student role fix করা হলো
      }, SetOptions(merge: true));

      await user?.reload();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile updated successfully!")),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  Future<void> _updatePassword() async {
    try {
      final currentPassword = _currentPasswordController.text.trim();
      final newPassword = _newPasswordController.text.trim();

      if (currentPassword.isEmpty || newPassword.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please enter both current and new password")),
          );
        }
        return;
      }

      final cred = EmailAuthProvider.credential(
        email: user!.email!,
        password: currentPassword,
      );

      await user!.reauthenticateWithCredential(cred);
      await user!.updatePassword(newPassword);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Password updated successfully!")),
        );
      }
      _currentPasswordController.clear();
      _newPasswordController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error updating password: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(150),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(1000)),
          child: AppBar(
            backgroundColor: Colors.indigoAccent,
            elevation: 8,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, size: 30, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  "Student Profile",
                  style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: CircleAvatar(
                radius: 50,
                backgroundImage: _imageBytes != null
                    ? MemoryImage(_imageBytes!)
                    : (user?.photoURL != null && user!.photoURL!.isNotEmpty
                    ? NetworkImage(user!.photoURL!)
                    : const AssetImage('assets/default_avatar.png') as ImageProvider),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(Icons.camera_alt, size: 20, color: Colors.indigo),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            TextField(controller: _nameController, decoration: const InputDecoration(labelText: "Name", border: OutlineInputBorder())),
            const SizedBox(height: 20),

            TextField(controller: _emailController, decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder()), readOnly: true),
            const SizedBox(height: 20),

            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: "Phone Number", border: OutlineInputBorder()), keyboardType: TextInputType.phone),
            const SizedBox(height: 20),

            ElevatedButton.icon(onPressed: _updateProfile, icon: const Icon(Icons.save), label: const Text("Save Changes")),
            const SizedBox(height: 30),

            TextField(controller: _currentPasswordController, obscureText: true, decoration: const InputDecoration(labelText: "Current Password", border: OutlineInputBorder())),
            const SizedBox(height: 10),

            TextField(controller: _newPasswordController, obscureText: true, decoration: const InputDecoration(labelText: "New Password", border: OutlineInputBorder())),
            const SizedBox(height: 10),

            ElevatedButton.icon(onPressed: _updatePassword, icon: const Icon(Icons.lock), label: const Text("Update Password")),
          ],
        ),
      ),
    );
  }
}
