import 'dart:convert';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class UserRegisterPage extends StatefulWidget {
  const UserRegisterPage({Key? key}) : super(key: key);

  @override
  _UserRegisterPageState createState() => _UserRegisterPageState();
}

class _UserRegisterPageState extends State<UserRegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isPasswordVisible = false;
  String _nameError = "";
  String _emailError = "";
  String _passwordError = "";
  String _imageError = "";

  final String _defaultRole = "2"; // "2" means regular user

  // Image upload variables
  final String cloudName = 'dha1rbcoi'; 
  final String uploadpreset = 'Mypreset'; 
  String CloudinaryUrl = "";
  bool Uploading = false;

  // ImagePicker
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedfile;
  Uint8List? _webImagePath;

  // Image picker function
  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _pickedfile = file;
      _imageError = "";
    });

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      setState(() {
        _webImagePath = bytes;
      });
    }
  }

  // Upload to Cloudinary function
  Future<void> uploadToCloudinary() async {
    if (_pickedfile == null) return;

    setState(() {
      Uploading = true;
    });

    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final req = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadpreset
        ..fields['folder'] = 'BookApp/Users';

      if (kIsWeb) {
        req.files.add(http.MultipartFile.fromBytes(
            'file', _webImagePath!, filename: _pickedfile!.name));
      } else {
        req.files.add(
            await http.MultipartFile.fromPath('file', _pickedfile!.path));
      }

      final result = await req.send();
      if (result.statusCode == 200) {
        final body = await result.stream.bytesToString();
        final jsonbody = json.decode(body);
        setState(() {
          CloudinaryUrl = jsonbody['secure_url'] ?? '';
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload failed: $e'), backgroundColor: Colors.red),
      );
    }

    setState(() {
      Uploading = false;
    });
  }

  // Validation function
  void _validateFields() {
    setState(() {
      // Name Validation
      _nameError = _nameController.text.trim().isEmpty
          ? "Please enter your full name"
          : "";

      // Email Validation
      _emailError = _emailController.text.trim().isEmpty
          ? "Email is required"
          : !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                  .hasMatch(_emailController.text.trim())
              ? 'Please enter a valid email'
              : '';

      // Password Strong Validation
      String password = _passwordController.text;
      if (password.isEmpty) {
        _passwordError = 'Password is required';
      } else if (password.length < 8) {
        _passwordError = 'Password must be at least 8 characters';
      } else if (!RegExp(r'[A-Z]').hasMatch(password)) {
        _passwordError = 'Password must contain at least 1 uppercase letter';
      } else if (!RegExp(r'[a-z]').hasMatch(password)) {
        _passwordError = 'Password must contain at least 1 lowercase letter';
      } else if (!RegExp(r'[0-9]').hasMatch(password)) {
        _passwordError = 'Password must contain at least 1 number';
      } else if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]')
          .hasMatch(password)) {
        _passwordError = 'Password must contain at least 1 special character';
      } else {
        _passwordError = '';
      }

      // Image Validation
      if (_pickedfile == null && CloudinaryUrl.isEmpty) {
        _imageError = "Please select a profile picture";
      } else {
        _imageError = "";
      }
    });
  }

  Future<void> _registerUser() async {
    _validateFields();

    // Agar koi error hai to submit na ho
    if (_nameError.isNotEmpty ||
        _emailError.isNotEmpty ||
        _passwordError.isNotEmpty ||
        _imageError.isNotEmpty) {
      return;
    }

    if (_pickedfile != null && CloudinaryUrl.isEmpty) {
      await uploadToCloudinary();
    }

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      final uid = userCredential.user!.uid;

      Map<String, dynamic> userData = {
        "name": name,
        "email": email,
        "role": _defaultRole,
        "createdAt": FieldValue.serverTimestamp(),
      };

      if (CloudinaryUrl.isNotEmpty) {
        userData["profilePicture"] = CloudinaryUrl;
      }

      await FirebaseFirestore.instance
          .collection("Users")
          .doc(email)
          .set(userData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Registered successfully'),
            backgroundColor: Colors.black),
      );

      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();
      setState(() {
        _pickedfile = null;
        _webImagePath = null;
        CloudinaryUrl = '';
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = MediaQuery.of(context).size.height * 0.8;

    // Image preview widget
    Widget imagePreview;
    if (CloudinaryUrl.isNotEmpty) {
      imagePreview = CircleAvatar(
        radius: 50,
        backgroundImage: NetworkImage(CloudinaryUrl),
      );
    } else if (kIsWeb && _webImagePath != null) {
      imagePreview = CircleAvatar(
        radius: 50,
        backgroundImage: MemoryImage(_webImagePath!),
      );
    } else {
      imagePreview = CircleAvatar(
        radius: 50,
        backgroundColor: Colors.grey[300],
        child: Icon(Icons.person, size: 50, color: Colors.grey[600]),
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
              Icons.person,
              size: 180,
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              height: cardHeight,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(60)),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Register Now',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Profile Picture Section
                      Column(
                        children: [
                          imagePreview,
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: _pickImage,
                            child: Text(
                              _pickedfile == null ? 'Add Profile Picture' : 'Change Picture',
                              style: const TextStyle(color: Colors.blue),
                            ),
                          ),
                          if (_imageError.isNotEmpty)
                            Text(_imageError,
                                style: const TextStyle(color: Colors.red)),
                          if (Uploading)
                            const CircularProgressIndicator(),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Name field
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: const Icon(
                            Icons.person,
                            color: Colors.black54,
                          ),
                          errorText: _nameError.isEmpty ? null : _nameError,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black),
                          ),
                        ),
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 20),

                      // Email field
                      TextField(
                        controller: _emailController,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Email',
                          prefixIcon: const Icon(
                            Icons.email,
                            color: Colors.black54,
                          ),
                          errorText: _emailError.isEmpty ? null : _emailError,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black),
                          ),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 20),

                      // Password field with eye toggle
                      TextField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(
                            Icons.lock,
                            color: Colors.black54,
                          ),
                          errorText: _passwordError.isEmpty ? null : _passwordError,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: Colors.black54,
                            ),
                            onPressed: () => setState(
                              () => _isPasswordVisible = !_isPasswordVisible,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Register button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: Uploading ? null : _registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: Text(
                            Uploading ? 'Uploading...' : 'Register',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // Link to Login
                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                            );
                          },
                          child: const Text(
                            'Already have an account? Login',
                            style: TextStyle(color: Colors.black),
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
