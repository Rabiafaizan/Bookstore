import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class AdminRegisterPage extends StatefulWidget {
  const AdminRegisterPage({Key? key}) : super(key: key);

  @override
  _AdminRegisterPageState createState() => _AdminRegisterPageState();
}

class _AdminRegisterPageState extends State<AdminRegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isPasswordVisible = false;
  String _nameError = "";
  String _emailError = "";
  String _passwordError = "";
  String? _selectedRoleId;

  // Image upload variables
  final String cloudName = 'dha1rbcoi'; // Aapka Cloudinary cloud name
  final String uploadpreset = 'Mypreset'; // Aapka upload preset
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
        ..fields['folder'] = 'BookApp/Admins'; // Admins folder mein store karenge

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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image uploaded successfully'), backgroundColor: Colors.green),
        );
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

  void _validateFields() {
    setState(() {
      // Name validation
      _nameError = _nameController.text.trim().isEmpty 
          ? 'Please enter name' 
          : _nameController.text.trim().length < 2
              ? 'Name must be at least 2 characters long'
              : '';
          
      // Email validation
      _emailError = _emailController.text.isEmpty 
          ? 'Please enter email'
          : !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(_emailController.text.trim())
              ? 'Please enter a valid email address'
              : '';

      // Password validation
      _passwordError = _passwordController.text.isEmpty
          ? 'Please enter password'
          : _passwordController.text.length < 6
              ? 'Password must be at least 6 characters long'
              : '';
    });
  }

  Future<void> _registerUser() async {
    _validateFields();
    
    if (_nameError.isNotEmpty || _emailError.isNotEmpty || _passwordError.isNotEmpty) {
      return;
    }
    
    if (_selectedRoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a role first!")),
      );
      return;
    }

    // Agar image select hai to pehle upload kar dete hain
    if (_pickedfile != null && CloudinaryUrl.isEmpty) {
      await uploadToCloudinary();
    }

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      // Firestore mein admin data save karenge with profile picture
      Map<String, dynamic> userData = {
        "name": name,
        "email": email,
        "role": _selectedRoleId,
        "createdAt": FieldValue.serverTimestamp(),
      };

      // Agar profile picture upload hui hai to URL add kar dete hain
      if (CloudinaryUrl.isNotEmpty) {
        userData["profilePicture"] = CloudinaryUrl;
      }

      await FirebaseFirestore.instance.collection("Users").doc(email).set(userData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name registered successfully as admin'),
          backgroundColor: Colors.green,
        ),
      );

      // Clear form after successful registration
      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();
      setState(() {
        _selectedRoleId = null;
        _nameError = "";
        _emailError = "";
        _passwordError = "";
        _pickedfile = null;
        _webImagePath = null;
        CloudinaryUrl = '';
      });

    } catch (e) {
      String errorMessage = 'Registration failed';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'email-already-in-use':
            errorMessage = 'Email already exists';
            break;
          case 'weak-password':
            errorMessage = 'Password is too weak';
            break;
          case 'invalid-email':
            errorMessage = 'Invalid email format';
            break;
          default:
            errorMessage = 'Registration failed: ${e.message}';
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double cardHeight = MediaQuery.of(context).size.height * 0.85; // Height thoda badha diya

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
        child: Icon(Icons.admin_panel_settings, size: 50, color: Colors.grey[600]),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background icon
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Icon(
              Icons.admin_panel_settings,
              size: 180,
              color: Colors.white.withOpacity(0.2),
            ),
          ),

          // White form card
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              height: cardHeight,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(60),
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title
                      const Text(
                        "Register Admin",
                        style: TextStyle(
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
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: _pickImage,
                                child: Text(
                                  _pickedfile == null ? 'Add Profile Picture' : 'Change Picture',
                                  style: const TextStyle(color: Colors.blue),
                                ),
                              ),
                              if (_pickedfile != null && CloudinaryUrl.isEmpty)
                                TextButton(
                                  onPressed: Uploading ? null : uploadToCloudinary,
                                  child: Text(
                                    Uploading ? 'Uploading...' : 'Upload',
                                    style: TextStyle(
                                      color: Uploading ? Colors.grey : Colors.green,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (Uploading)
                            const Padding(
                              padding: EdgeInsets.only(top: 8.0),
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Name Field
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          labelStyle: const TextStyle(color: Colors.black54),
                          prefixIcon: const Icon(
                            Icons.person_outline,
                            color: Colors.black54,
                          ),
                          errorText: _nameError.isEmpty ? null : _nameError,
                          errorStyle: const TextStyle(color: Colors.red),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        textCapitalization: TextCapitalization.words,
                        keyboardType: TextInputType.name,
                      ),
                      const SizedBox(height: 20),

                      // Email Field
                      TextField(
                        controller: _emailController,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          labelStyle: const TextStyle(color: Colors.black54),
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: Colors.black54,
                          ),
                          errorText: _emailError.isEmpty ? null : _emailError,
                          errorStyle: const TextStyle(color: Colors.red),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                      ),
                      const SizedBox(height: 20),

                      // Password Field
                      TextField(
                        controller: _passwordController,
                        obscureText: !_isPasswordVisible,
                        style: const TextStyle(color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          labelStyle: const TextStyle(color: Colors.black54),
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: Colors.black54,
                          ),
                          errorText: _passwordError.isEmpty ? null : _passwordError,
                          errorStyle: const TextStyle(color: Colors.red),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: Colors.black54,
                            ),
                            onPressed: () => setState(() => 
                                _isPasswordVisible = !_isPasswordVisible),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Role Selection Dropdown
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey.shade50,
                        ),
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection("Roles").snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }

                            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text("No roles available"),
                              );
                            }

                            final roles = snapshot.data!.docs;

                            return DropdownButton<String>(
                              isExpanded: true,
                              value: _selectedRoleId,
                              hint: const Text("Select Admin Role", style: TextStyle(color: Colors.black54)),
                              underline: const SizedBox(),
                              icon: const Icon(Icons.arrow_drop_down, color: Colors.black54),
                              items: roles.map((role) {
                                final roleData = role.data() as Map<String, dynamic>;
                                return DropdownMenuItem<String>(
                                  value: roleData["RoleId"]?.toString() ?? role.id,
                                  child: Text(
                                    roleData["RoleName"] ?? "Unknown Role",
                                    style: const TextStyle(color: Colors.black),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedRoleId = value;
                                });
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Register button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: Uploading ? null : _registerUser,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            Uploading ? 'Processing...' : 'Register Admin',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                            ),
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