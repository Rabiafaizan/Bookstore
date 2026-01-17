import 'dart:convert';
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:bookapp/AdminArea/ShowMainCate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class Maincategory extends StatefulWidget {
  const Maincategory({Key? key}) : super(key: key);

  @override
  _MaincategoryState createState() => _MaincategoryState();
}

class _MaincategoryState extends State<Maincategory> {
  TextEditingController CategoryNameController = TextEditingController();
  final CollectionReference mainCategoryCollection = FirebaseFirestore.instance
      .collection('MainCategory');

  final String cloudName = 'dha1rbcoi';
  final String uploadpreset = 'Mypreset';
  String CloudinaryUrl = "";
  bool Uploading = false;

  // ImagePicker
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedfile;
  Uint8List? _webImagePath;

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

  Future<void> UploadCloudinary() async {
    if (_pickedfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please pick an image first'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      Uploading = true;
    });

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadpreset
      ..fields['folder'] = 'BookApp';
    if (kIsWeb) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _webImagePath!,
          filename: _pickedfile!.name,
        ),
      );
    } else {
      req.files.add(
        await http.MultipartFile.fromPath('file', _pickedfile!.path),
      );
    }
    final result = await req.send();
    if (result.statusCode == 200) {
      final body = await result.stream.bytesToString();
      final jsonbody = json.decode(body);
      setState(() {
        CloudinaryUrl = jsonbody['secure_url'] ?? '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image Uploaded Successfully'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload Failed: ${result.statusCode}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    setState(() {
      Uploading = false;
    });
  }

  void AddMainCate() async {
    String CategoryName = CategoryNameController.text.trim();

    if (CategoryName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a category name'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (CloudinaryUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please upload an image'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    try {
      QuerySnapshot snapshot = await mainCategoryCollection.get();
      int nextId = snapshot.docs.length + 1;

      await mainCategoryCollection.add({
        'Mainid': nextId,
        'categoryName': CategoryName,
        'CategoryImage': CloudinaryUrl,
        'createdDate': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Category Added Successfully'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      CategoryNameController.clear();
      setState(() {
        _pickedfile = null;
        _webImagePath = null;
        CloudinaryUrl = '';
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget imagePreview;
    if (CloudinaryUrl.isNotEmpty) {
      imagePreview = Image.network(
        CloudinaryUrl,
        height: 150,
        fit: BoxFit.cover,
      );
    } else if (kIsWeb && _webImagePath != null) {
      imagePreview = Image.memory(
        _webImagePath!,
        height: 150,
        fit: BoxFit.cover,
      );
    } else {
      imagePreview = Text(
        'No Image is selected',
        style: TextStyle(
          color: Colors.white70,
          fontSize: 16,
          fontFamily: 'Poppins',
        ),
      );
    }
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final isSmallScreen = size.height < 700;

    return Scaffold(
      backgroundColor: Color(0xFF141413),
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Color(0xFF141413),

        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.white, size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,

        child: Stack(
          children: [
            // Decorative curved shapes in background
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom,
                  ),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? size.width * 0.15 : 24.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Back button
                          SizedBox(height: isSmallScreen ? 15 : 20),
                          // GestureDetector(
                          //   onTap: () => Navigator.pop(context),
                          //   child: Container(
                          //     padding: const EdgeInsets.all(12),
                          //     child: Icon(
                          //       Icons.arrow_back_ios,
                          //       color: Colors.white,
                          //       size: isTablet ? 28 : 24,
                          //     ),
                          //   ),
                          // ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 100
                                : 80,
                          ),
                          // Add Category title
                          Text(
                            'Add Category',
                            style: TextStyle(
                              fontSize: isTablet
                                  ? 48
                                  : isSmallScreen
                                  ? 30
                                  : 40,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 56
                                : isTablet
                                ? 100
                                : 80,
                          ),
                          // Category Name field
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: CategoryNameController,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Category Name',
                                hintStyle: TextStyle(
                                  color: Colors.white70,
                                  fontSize: isTablet ? 18 : 16,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 24 : 20,
                                  vertical: isTablet ? 22 : 18,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 50
                                : 40,
                          ),
                          // Image Upload Field
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: InkWell(
                              onTap: _pickImage,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 24 : 20,
                                  vertical: isTablet ? 22 : 18,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Select Image',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: isTablet ? 18 : 16,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    Icon(
                                      Icons.image,
                                      color: Colors.white70,
                                      size: isTablet ? 28 : 24,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 50
                                : 40,
                          ),
                          // Image Preview
                          Container(
                            width: double.infinity,
                            alignment: Alignment.center,
                            child: imagePreview,
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 50
                                : 40,
                          ),
                          // Upload to Cloudinary Button
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF616161), Color(0xFF494949)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ElevatedButton(
                              onPressed: Uploading ? null : UploadCloudinary,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: EdgeInsets.symmetric(
                                  vertical: isTablet ? 22 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                Uploading ? 'Uploading...' : 'Upload Image',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                  fontSize: isTablet ? 20 : 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 50
                                : 40,
                          ),
                          // Add Category Button
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF616161), Color(0xFF494949)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ElevatedButton(
                              onPressed: AddMainCate,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: EdgeInsets.symmetric(
                                  vertical: isTablet ? 22 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Add Category',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                  fontSize: isTablet ? 20 : 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 40
                                : 30,
                          ),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF616161), Color(0xFF494949)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ShowMainCate(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: EdgeInsets.symmetric(
                                  vertical: isTablet ? 22 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Show Category',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                  fontSize: isTablet ? 20 : 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen
                                ? 20
                                : isTablet
                                ? 50
                                : 40,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      drawer: DrawerPage(),
    );
  }
}
