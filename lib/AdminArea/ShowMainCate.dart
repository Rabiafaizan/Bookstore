import 'dart:typed_data';
import 'dart:convert';
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:bookapp/AdminArea/MainCategory.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ShowMainCate extends StatefulWidget {
  const ShowMainCate({Key? key}) : super(key: key);

  @override
  _ShowMainCateState createState() => _ShowMainCateState();
}

class _ShowMainCateState extends State<ShowMainCate> {
  final CollectionReference mainCategoryCollection = FirebaseFirestore.instance
      .collection('MainCategory');

  // Cloudinary configuration
  final String cloudName = 'dha1rbcoi';
  final String uploadpreset = 'Mypreset';

  // Delete function
  Future<void> _deleteCategory(String docId, String categoryName) async {
    try {
      // Show confirmation dialog
      bool? shouldDelete = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2D2D2B),
            title: const Text(
              'Delete Category',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'Are you sure you want to delete "$categoryName"?',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          );
        },
      );

      if (shouldDelete == true) {
        await mainCategoryCollection.doc(docId).delete();

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Category "$categoryName" deleted successfully'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting category: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Update function
  // Update function with responsive dialog
  Future<void> _updateCategory(
    String docId,
    Map<String, dynamic> currentData,
  ) async {
    final TextEditingController nameController = TextEditingController();
    String? updatedImageUrl;
    XFile? pickedFile;
    Uint8List? webImagePath;
    bool uploading = false;

    // Initialize with current data
    nameController.text = currentData['categoryName'] ?? '';
    updatedImageUrl = currentData['CategoryImage'];

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        final size = MediaQuery.of(context).size;
        final isTablet = size.width > 600;
        final isSmallScreen = size.height < 700;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF2D2D2B),
              title: const Text(
                'Update Category',
                style: TextStyle(color: Colors.white),
              ),
              content: SizedBox(
                width: isTablet ? 500 : size.width * 0.85,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Category Name Field
                      TextField(
                        controller: nameController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Category Name',
                          labelStyle: const TextStyle(color: Colors.white70),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.3),
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Colors.blue),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 15 : 20),

                      // Current Image Display
                      if (updatedImageUrl != null &&
                          updatedImageUrl!.isNotEmpty)
                        Column(
                          children: [
                            const Text(
                              'Current Image:',
                              style: TextStyle(color: Colors.white70),
                            ),
                            SizedBox(height: isSmallScreen ? 6 : 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: kIsWeb && webImagePath != null
                                  ? Image.memory(
                                      webImagePath!,
                                      height: isTablet
                                          ? 120
                                          : isSmallScreen
                                          ? 80
                                          : 100,
                                      width: isTablet
                                          ? 120
                                          : isSmallScreen
                                          ? 80
                                          : 100,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.network(
                                      updatedImageUrl!,
                                      height: isTablet
                                          ? 120
                                          : isSmallScreen
                                          ? 80
                                          : 100,
                                      width: isTablet
                                          ? 120
                                          : isSmallScreen
                                          ? 80
                                          : 100,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Container(
                                              height: isTablet
                                                  ? 120
                                                  : isSmallScreen
                                                  ? 80
                                                  : 100,
                                              width: isTablet
                                                  ? 120
                                                  : isSmallScreen
                                                  ? 80
                                                  : 100,
                                              color: Colors.grey[700],
                                              child: const Icon(
                                                Icons.broken_image,
                                                color: Colors.white54,
                                              ),
                                            );
                                          },
                                    ),
                            ),
                            SizedBox(height: isSmallScreen ? 10 : 15),
                          ],
                        ),

                      // Pick New Image Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: uploading
                              ? null
                              : () async {
                                  final ImagePicker picker = ImagePicker();
                                  final file = await picker.pickImage(
                                    source: ImageSource.gallery,
                                  );
                                  if (file != null) {
                                    setDialogState(() {
                                      pickedFile = file;
                                    });
                                    if (kIsWeb) {
                                      final bytes = await file.readAsBytes();
                                      setDialogState(() {
                                        webImagePath = bytes;
                                      });
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: isSmallScreen ? 12 : 16,
                              horizontal: 20,
                            ),
                          ),
                          icon: Icon(
                            Icons.image,
                            size: isSmallScreen ? 18 : 20,
                          ),
                          label: Text(
                            pickedFile != null
                                ? 'Change Image'
                                : 'Pick New Image',
                            style: TextStyle(fontSize: isSmallScreen ? 14 : 16),
                          ),
                        ),
                      ),

                      if (pickedFile != null) ...[
                        SizedBox(height: isSmallScreen ? 10 : 15),
                        // Upload to Cloudinary Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: uploading
                                ? null
                                : () async {
                                    setDialogState(() {
                                      uploading = true;
                                    });

                                    try {
                                      final uri = Uri.parse(
                                        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
                                      );
                                      final req =
                                          http.MultipartRequest('POST', uri)
                                            ..fields['upload_preset'] =
                                                uploadpreset
                                            ..fields['folder'] = 'BookApp';

                                      if (kIsWeb) {
                                        req.files.add(
                                          http.MultipartFile.fromBytes(
                                            'file',
                                            webImagePath!,
                                            filename: pickedFile!.name,
                                          ),
                                        );
                                      } else {
                                        req.files.add(
                                          await http.MultipartFile.fromPath(
                                            'file',
                                            pickedFile!.path,
                                          ),
                                        );
                                      }

                                      final result = await req.send();
                                      if (result.statusCode == 200) {
                                        final body = await result.stream
                                            .bytesToString();
                                        final jsonbody = json.decode(body);
                                        setDialogState(() {
                                          updatedImageUrl =
                                              jsonbody['secure_url'] ?? '';
                                        });
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Image uploaded successfully',
                                            ),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Upload failed: ${result.statusCode}',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('Upload error: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }

                                    setDialogState(() {
                                      uploading = false;
                                    });
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                vertical: isSmallScreen ? 12 : 16,
                                horizontal: 20,
                              ),
                            ),
                            icon: uploading
                                ? SizedBox(
                                    width: isSmallScreen ? 16 : 20,
                                    height: isSmallScreen ? 16 : 20,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    Icons.cloud_upload,
                                    size: isSmallScreen ? 18 : 20,
                                  ),
                            label: Text(
                              uploading ? 'Uploading...' : 'Upload Image',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 14 : 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: uploading
                      ? null
                      : () async {
                          // Validate input
                          if (nameController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a category name'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          try {
                            // Update document in Firestore
                            await mainCategoryCollection.doc(docId).update({
                              'categoryName': nameController.text.trim(),
                              'CategoryImage': updatedImageUrl ?? '',
                              'updatedDate': DateTime.now().toString(),
                            });

                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Category updated successfully'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error updating category: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: const Text(
                    'Update',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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

        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? size.width * 0.15 : 24.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: isSmallScreen ? 20 : 40),
                  Text(
                    'Categories',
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
                        ? 20
                        : isTablet
                        ? 50
                        : 40,
                  ),

                  // StreamBuilder for categories
                  StreamBuilder<QuerySnapshot>(
                    stream: mainCategoryCollection.snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            "Error: ${snapshot.error}",
                            style: const TextStyle(color: Colors.red),
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        );
                      }
                      final docs = snapshot.data!.docs;
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            "No categories found",
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: isTablet ? 40 : 20,
                          dataRowMinHeight: 65,
                          dataRowMaxHeight: 75,
                          headingRowColor: WidgetStateProperty.all(
                            Colors.white.withOpacity(0.1),
                          ),
                          dataRowColor: WidgetStateProperty.all(
                            Colors.white.withOpacity(0.05),
                          ),
                          dataTextStyle: TextStyle(
                            color: Colors.white,
                            fontSize: isTablet ? 16 : 14,
                            fontFamily: 'Poppins',
                          ),
                          headingTextStyle: TextStyle(
                            color: Colors.white,
                            fontSize: isTablet ? 18 : 16,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Poppins',
                          ),
                          columns: const [
                            DataColumn(label: Text('Image')),
                            DataColumn(label: Text('Category Name')),
                            DataColumn(label: Text('Created At')),
                            DataColumn(label: Text('Delete')),
                            DataColumn(label: Text('Update')),
                          ],
                          rows: docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final docId = doc.id;
                            final categoryName =
                                data['categoryName'] ?? 'Unknown';

                            return DataRow(
                              cells: [
                                // Image
                                DataCell(
                                  data['CategoryImage'] != null &&
                                          data['CategoryImage'] != ''
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            data['CategoryImage'],
                                            height: 60,
                                            width: 50,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    height: 60,
                                                    width: 50,
                                                    color: Colors.grey[700],
                                                    child: const Icon(
                                                      Icons.broken_image,
                                                      color: Colors.white54,
                                                    ),
                                                  );
                                                },
                                          ),
                                        )
                                      : Container(
                                          height: 60,
                                          width: 50,
                                          color: Colors.grey[700],
                                          child: const Icon(
                                            Icons.image_not_supported,
                                            color: Colors.white54,
                                          ),
                                        ),
                                ),

                                // Category Name
                                DataCell(Text(categoryName)),

                                // Created At
                                DataCell(
                                  Text(data['createdDate']?.toString() ?? ''),
                                ),

                                // Delete Button
                                DataCell(
                                  IconButton(
                                    onPressed: () =>
                                        _deleteCategory(docId, categoryName),
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Delete Category',
                                    splashRadius: 20,
                                  ),
                                ),

                                // Update Button
                                DataCell(
                                  IconButton(
                                    onPressed: () =>
                                        _updateCategory(docId, data),
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                    ),
                                    tooltip: 'Update Category',
                                    splashRadius: 20,
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),

                  SizedBox(
                    height: isSmallScreen
                        ? 20
                        : isTablet
                        ? 40
                        : 30,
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
                            builder: (context) => Maincategory(),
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
                        ? 50
                        : 40,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      drawer: DrawerPage(),
    );
  }
}
