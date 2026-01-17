import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';
import 'package:google_fonts/google_fonts.dart';

class UpdateProfilePage extends StatefulWidget {
  final String currentName;
  final String currentProfilePicture;

  const UpdateProfilePage({
    Key? key,
    required this.currentName,
    required this.currentProfilePicture,
  }) : super(key: key);

  @override
  _UpdateProfilePageState createState() => _UpdateProfilePageState();
}

class _UpdateProfilePageState extends State<UpdateProfilePage> {
  final _nameController = TextEditingController();
  String _nameError = "";
  String _imageError = "";
  final String cloudName = 'dha1rbcoi';
  final String uploadPreset = 'Mypreset';
  String cloudinaryUrl = "";
  bool uploading = false;
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedFile;
  Uint8List? _webImagePath;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.currentName;
    cloudinaryUrl = widget.currentProfilePicture;
  }

  
  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;


    const maxSize = 5 * 1024 * 1024; // 5MB in bytes
    final bytes = await file.readAsBytes();
    if (bytes.length > maxSize) {
      setState(() {
        _imageError = "Image must be less than 5MB";
      });
      return;
    }

    final extension = file.name.toLowerCase();
    if (!extension.endsWith('.jpg') && !extension.endsWith('.jpeg') && !extension.endsWith('.png')) {
      setState(() {
        _imageError = "Only JPG, JPEG, or PNG images are allowed";
      });
      return;
    }

    setState(() {
      _pickedFile = file;
      _imageError = "";
      if (kIsWeb) {
        _webImagePath = bytes;
      }
    });
  }

  // Upload to Cloudinary function
  Future<bool> _uploadToCloudinary() async {
    if (_pickedFile == null) return false;

    setState(() {
      uploading = true;
    });

    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final req = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..fields['folder'] = 'BookApp/Users';

      if (kIsWeb) {
        req.files.add(http.MultipartFile.fromBytes(
            'file', _webImagePath!, filename: _pickedFile!.name));
      } else {
        req.files.add(
            await http.MultipartFile.fromPath('file', _pickedFile!.path));
      }

      final result = await req.send();
      if (result.statusCode == 200) {
        final body = await result.stream.bytesToString();
        final jsonBody = json.decode(body);
        setState(() {
          cloudinaryUrl = jsonBody['secure_url'] ?? widget.currentProfilePicture;
        });
        return true;
      } else {
        throw Exception('Failed to upload image: ${result.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload failed: $e'), backgroundColor: Colors.red),
      );
      return false;
    } finally {
      setState(() {
        uploading = false;
      });
    }
  }

  // Validate fields
  void _validateFields() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty
          ? "Please enter your full name"
          : "";
    });
  }

  // Update user profile
  Future<void> _updateUser() async {
    _validateFields();

    if (_nameError.isNotEmpty) return;

    bool imageUploaded = false;
    if (_pickedFile != null && cloudinaryUrl == widget.currentProfilePicture) {
      imageUploaded = await _uploadToCloudinary();
      if (!imageUploaded) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update profile picture'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userData = {
          "name": _nameController.text.trim(),
          "updatedAt": FieldValue.serverTimestamp(),
          "profilePicture": cloudinaryUrl.isNotEmpty ? cloudinaryUrl : widget.currentProfilePicture,
        };

        await FirebaseFirestore.instance
            .collection("Users")
            .doc(user.email)
            .update(userData);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.black,
          ),
        );

        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = MediaQuery.of(context).size.height * 0.75;

    // Image preview widget
    Widget imagePreview;
    if (cloudinaryUrl.isNotEmpty && _pickedFile == null) {
      imagePreview = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.shade200.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 60,
          backgroundImage: NetworkImage(cloudinaryUrl),
        ),
      );
    } else if (kIsWeb && _webImagePath != null) {
      imagePreview = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.shade200.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 60,
          backgroundImage: MemoryImage(_webImagePath!),
        ),
      );
    } else if (_pickedFile != null && !kIsWeb) {
      imagePreview = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.shade200.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 60,
          backgroundImage: FileImage(File(_pickedFile!.path)),
        ),
      );
    } else {
      imagePreview = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.shade200.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 60,
          backgroundColor: Colors.grey[300],
          child: Icon(Icons.person, size: 60, color: Colors.grey[600]),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Icon(
              Icons.edit,
              size: 180,
              color: Colors.white.withOpacity(0.15),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              height: cardHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(80),
                  topRight: Radius.circular(80),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.shade100.withOpacity(0.2),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Update Profile',
                        style: GoogleFonts.poppins(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 30),
                      // Profile Picture Section
                      Column(
                        children: [
                          imagePreview,
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _pickImage,
                            child: Text(
                              _pickedFile == null ? 'Change Profile Picture' : 'Change Picture',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.blue,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (_imageError.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _imageError,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          if (uploading)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: CircularProgressIndicator(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      // Name field
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.poppins(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          labelStyle: GoogleFonts.poppins(color: Colors.black54),
                          prefixIcon: const Icon(
                            Icons.person,
                            color: Colors.black54,
                          ),
                          errorText: _nameError.isEmpty ? null : _nameError,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.blue, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.red, width: 2),
                          ),
                        ),
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 30),
                      // Update button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: uploading ? null : _updateUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                            shadowColor: Colors.transparent,
                          ).copyWith(
                            backgroundColor: MaterialStateProperty.resolveWith<Color>(
                              (states) => Colors.black,
                            ),
                            overlayColor: MaterialStateProperty.resolveWith<Color>(
                              (states) => Colors.blue.withOpacity(0.2),
                            ),
                          ),
                          child: Text(
                            uploading ? 'Uploading...' : 'Update Profile',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Back button
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Back',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}