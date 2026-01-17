import 'dart:convert';
import 'dart:typed_data';
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'AddBook.dart';

class ShowBooks extends StatefulWidget {
  const ShowBooks({Key? key}) : super(key: key);

  @override
  _ShowBooksState createState() => _ShowBooksState();
}

class _ShowBooksState extends State<ShowBooks> {
  final CollectionReference bookCollection = FirebaseFirestore.instance
      .collection('Books');
  final CollectionReference mainCategoryCollection = FirebaseFirestore.instance
      .collection('MainCategory');

  // Cloudinary configuration
  final String cloudName = 'dha1rbcoi';
  final String uploadPreset = 'Mypreset';

  // Fetch categories for dropdown
  List<String> categories = [];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    QuerySnapshot snapshot = await mainCategoryCollection.get();
    setState(() {
      categories = snapshot.docs
          .map((doc) => doc['categoryName'] as String)
          .toList();
    });
  }

  // Delete function
  Future<void> _deleteBook(String docId, String bookTitle) async {
    try {
      bool? shouldDelete = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2D2D2B),
            title: const Text(
              'Delete Book',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'Are you sure you want to delete "$bookTitle"?',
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
        await bookCollection.doc(docId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Book "$bookTitle" deleted successfully'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting book: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Update function
  Future<void> _updateBook(
    String docId,
    Map<String, dynamic> currentData,
  ) async {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController authorController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    final TextEditingController priceController = TextEditingController();
    final TextEditingController stockQuantityController =
        TextEditingController();
    String? selectedGenre = currentData['genre'];
    bool isBestseller = currentData['isBestseller'] ?? false;
    DateTime? releaseDate = currentData['releaseDate'] != null
        ? DateTime.parse(currentData['releaseDate'])
        : null;
    String? updatedImageUrl = currentData['coverImage'];
    XFile? pickedFile;
    Uint8List? webImagePath;
    bool uploading = false;

    // Initialize with current data
    titleController.text = currentData['title'] ?? '';
    authorController.text = currentData['author'] ?? '';
    descriptionController.text = currentData['description'] ?? '';
    priceController.text = currentData['price']?.toString() ?? '';
    stockQuantityController.text =
        currentData['stockQuantity']?.toString() ?? '';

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
                'Update Book',
                style: TextStyle(color: Colors.white),
              ),
              content: SizedBox(
                width: isTablet ? 500 : size.width * 0.85,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title Field
                      TextField(
                        controller: titleController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Book Title',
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
                      // Author Field
                      TextField(
                        controller: authorController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Author Name',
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
                      // Genre Dropdown
                      DropdownButtonFormField<String>(
                        value: selectedGenre,
                        dropdownColor: Colors.black,
                        hint: const Text(
                          'Select Genre',
                          style: TextStyle(color: Colors.white70),
                        ),
                        items: categories.map((String category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(
                              category,
                              style: const TextStyle(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            selectedGenre = value;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'Genre',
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
                      // Description Field
                      TextField(
                        controller: descriptionController,
                        style: const TextStyle(color: Colors.white),
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Book Description',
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
                      // Price Field
                      TextField(
                        controller: priceController,
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Price (PKR)',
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
                      // Stock Quantity Field
                      TextField(
                        controller: stockQuantityController,
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Stock Quantity',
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
                      // Release Date Picker
                      InkWell(
                        onTap: () async {
                          final DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: releaseDate ?? DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null && picked != releaseDate) {
                            setDialogState(() {
                              releaseDate = picked;
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Release Date',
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
                          child: Text(
                            releaseDate == null
                                ? 'Select Release Date'
                                : DateFormat('yyyy-MM-dd').format(releaseDate!),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 15 : 20),
                      // Bestseller Checkbox
                      Row(
                        children: [
                          Checkbox(
                            value: isBestseller,
                            onChanged: (value) {
                              setDialogState(() {
                                isBestseller = value ?? false;
                              });
                            },
                            activeColor: Colors.green,
                          ),
                          const Text(
                            'Mark as Bestseller',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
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
                                                uploadPreset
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
                                        final jsonBody = json.decode(body);
                                        setDialogState(() {
                                          updatedImageUrl =
                                              jsonBody['secure_url'] ?? '';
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
                          // Validation
                          if (titleController.text.trim().isEmpty ||
                              authorController.text.trim().isEmpty ||
                              descriptionController.text.trim().isEmpty ||
                              priceController.text.trim().isEmpty ||
                              stockQuantityController.text.trim().isEmpty ||
                              selectedGenre == null ||
                              updatedImageUrl == null ||
                              updatedImageUrl!.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please fill all fields and upload an image',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          if (double.tryParse(priceController.text.trim()) ==
                                  null ||
                              double.parse(priceController.text.trim()) < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid price'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          if (int.tryParse(
                                    stockQuantityController.text.trim(),
                                  ) ==
                                  null ||
                              int.parse(stockQuantityController.text.trim()) <
                                  0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid stock quantity',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          try {
                            await bookCollection.doc(docId).update({
                              'title': titleController.text.trim(),
                              'author': authorController.text.trim(),
                              'genre': selectedGenre,
                              'description': descriptionController.text.trim(),
                              'coverImage': updatedImageUrl,
                              'price': double.parse(
                                priceController.text.trim(),
                              ),
                              'stockQuantity': int.parse(
                                stockQuantityController.text.trim(),
                              ),
                              'releaseDate': releaseDate != null
                                  ? DateFormat(
                                      'yyyy-MM-dd',
                                    ).format(releaseDate!)
                                  : DateFormat(
                                      'yyyy-MM-dd',
                                    ).format(DateTime.now()),
                              'isBestseller': isBestseller,
                              'updatedDate': DateFormat(
                                'yyyy-MM-dd',
                              ).format(DateTime.now()),
                            });
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Book updated successfully'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error updating book: $e'),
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
                    'Books',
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
                  // StreamBuilder for books
                  StreamBuilder<QuerySnapshot>(
                    stream: bookCollection.snapshots(),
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
                            "No books found",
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
                            DataColumn(label: Text('Title')),
                            DataColumn(label: Text('Author')),
                            DataColumn(label: Text('Genre')),
                            DataColumn(label: Text('Description')),
                            DataColumn(label: Text('Price')),
                            DataColumn(label: Text('Stock')),
                            DataColumn(label: Text('Created At')),
                            DataColumn(label: Text('Delete')),
                            DataColumn(label: Text('Update')),
                          ],
                          rows: docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final docId = doc.id;
                            final bookTitle = data['title'] ?? 'Unknown';

                            return DataRow(
                              cells: [
                                // Image
                                DataCell(
                                  data['coverImage'] != null &&
                                          data['coverImage'] != ''
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            data['coverImage'],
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
                                // Title
                                DataCell(Text(bookTitle)),
                                // Author
                                DataCell(Text(data['author'] ?? '')),
                                // Genre
                                DataCell(Text(data['genre'] ?? '')),
                                // Genre
                                DataCell(Text(data['description'] ?? '')),
                                // Price
                                DataCell(
                                  Text(
                                    'PKR ${data['price']?.toString() ?? ''}',
                                  ),
                                ),
                                // Stock Quantity
                                DataCell(
                                  Text(data['stockQuantity']?.toString() ?? ''),
                                ),
                                // Created At
                                DataCell(
                                  Text(data['createdDate']?.toString() ?? ''),
                                ),
                                // Delete Button
                                DataCell(
                                  IconButton(
                                    onPressed: () =>
                                        _deleteBook(docId, bookTitle),
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Delete Book',
                                    splashRadius: 20,
                                  ),
                                ),
                                // Update Button
                                DataCell(
                                  IconButton(
                                    onPressed: () => _updateBook(docId, data),
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                    ),
                                    tooltip: 'Update Book',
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
                  // Add Book Button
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
                            builder: (context) => const AddBook(),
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
                        'Add Book',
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
