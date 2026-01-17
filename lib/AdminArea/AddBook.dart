import 'dart:convert';
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:bookapp/AdminArea/ShowBooks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class AddBook extends StatefulWidget {
  const AddBook({Key? key}) : super(key: key);

  @override
  _AddBookState createState() => _AddBookState();
}

class _AddBookState extends State<AddBook> {
  // Controllers
  final TextEditingController titleController = TextEditingController();
  final TextEditingController authorController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockQuantityController = TextEditingController();

  // Form state
  String? selectedGenre;
  bool isBestseller = false;
  DateTime? releaseDate;

  // Firebase collections
  final CollectionReference bookCollection = FirebaseFirestore.instance.collection('Books');
  final CollectionReference mainCategoryCollection = FirebaseFirestore.instance.collection('MainCategory');

  // Cloudinary config (Move to environment variables in production)
  final String cloudName = 'dha1rbcoi';
  final String uploadPreset = 'Mypreset';
  String cloudinaryUrl = "";
  
  // Loading states
  bool uploading = false;
  bool addingBook = false;

  // Image picker
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedFile;
  Uint8List? _webImagePath;

  // Categories
  List<String> categories = [];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    titleController.dispose();
    authorController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockQuantityController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      QuerySnapshot snapshot = await mainCategoryCollection.get();
      setState(() {
        categories = snapshot.docs
            .map((doc) => doc['categoryName'] as String)
            .toList();
      });
    } catch (e) {
      _showSnackBar('Error fetching categories: $e', Colors.red);
    }
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      
      setState(() {
        _pickedFile = file;
      });

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        setState(() {
          _webImagePath = bytes;
        });
      }
    } catch (e) {
      _showSnackBar('Error picking image: $e', Colors.red);
    }
  }

  Future<void> uploadCloudinary() async {
    if (_pickedFile == null) {
      _showSnackBar('Please pick an image first', Colors.red);
      return;
    }

    setState(() {
      uploading = true;
    });

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );
      final req = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..fields['folder'] = 'BookApp';
        
      if (kIsWeb) {
        req.files.add(
          http.MultipartFile.fromBytes(
            'file',
            _webImagePath!,
            filename: _pickedFile!.name,
          ),
        );
      } else {
        req.files.add(
          await http.MultipartFile.fromPath('file', _pickedFile!.path),
        );
      }

      final result = await req.send();
      
      if (result.statusCode == 200) {
        final body = await result.stream.bytesToString();
        final jsonBody = json.decode(body);
        setState(() {
          cloudinaryUrl = jsonBody['secure_url'] ?? '';
        });
        _showSnackBar('Image uploaded successfully', Colors.green);
      } else {
        _showSnackBar('Upload failed: ${result.statusCode}', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Upload error: $e', Colors.red);
    } finally {
      setState(() {
        uploading = false;
      });
    }
  }

  Future<void> addBook() async {
    if (!_validateFields()) return;

    setState(() {
      addingBook = true;
    });

    try {
      // Use Firestore auto-generated document ID
      DocumentReference docRef = await bookCollection.add({
        'title': titleController.text.trim(),
        'author': authorController.text.trim(),
        'genre': selectedGenre,
        'description': descriptionController.text.trim(),
        'coverImage': cloudinaryUrl,
        'price': double.parse(priceController.text.trim()),
        'stockQuantity': int.parse(stockQuantityController.text.trim()),
        'releaseDate': releaseDate != null
            ? DateFormat('yyyy-MM-dd').format(releaseDate!)
            : DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'isBestseller': isBestseller,
        'createdDate': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'averageRating': 0.0,
        'reviewCount': 0,
        'isActive': true, // Added for soft delete functionality
      });

      _showSnackBar('Book added successfully!', Colors.green);
      _clearFields();
      
      // Optional: Navigate to show books page
      // Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => ShowBooks()));
      
    } catch (e) {
      _showSnackBar('Error adding book: $e', Colors.red);
    } finally {
      setState(() {
        addingBook = false;
      });
    }
  }

  bool _validateFields() {
    String title = titleController.text.trim();
    String author = authorController.text.trim();
    String description = descriptionController.text.trim();
    String price = priceController.text.trim();
    String stockQuantity = stockQuantityController.text.trim();

    // Check empty fields
    if (title.isEmpty ||
        author.isEmpty ||
        description.isEmpty ||
        price.isEmpty ||
        stockQuantity.isEmpty ||
        selectedGenre == null ||
        cloudinaryUrl.isEmpty) {
      _showSnackBar('Please fill all fields and upload an image', Colors.red);
      return false;
    }

    // Validate price
    double? parsedPrice = double.tryParse(price);
    if (parsedPrice == null || parsedPrice <= 0) {
      _showSnackBar('Please enter a valid price greater than 0', Colors.red);
      return false;
    }

    // Validate stock quantity
    int? parsedStock = int.tryParse(stockQuantity);
    if (parsedStock == null || parsedStock < 0) {
      _showSnackBar('Please enter a valid stock quantity (0 or greater)', Colors.red);
      return false;
    }

    return true;
  }

  void _clearFields() {
    titleController.clear();
    authorController.clear();
    descriptionController.clear();
    priceController.clear();
    stockQuantityController.clear();
    setState(() {
      _pickedFile = null;
      _webImagePath = null;
      cloudinaryUrl = '';
      selectedGenre = null;
      isBestseller = false;
      releaseDate = null;
    });
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(), // Can't select future dates
    );
    if (picked != null && picked != releaseDate) {
      setState(() {
        releaseDate = picked;
      });
    }
  }

  Widget _buildImagePreview() {
    if (cloudinaryUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          cloudinaryUrl,
          height: 150,
          width: 150,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 150,
              width: 150,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.error, color: Colors.red),
            );
          },
        ),
      );
    } else if (kIsWeb && _webImagePath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          _webImagePath!,
          height: 150,
          width: 150,
          fit: BoxFit.cover,
        ),
      );
    } else {
      return Container(
        height: 150,
        width: 150,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, color: Colors.white70, size: 40),
            SizedBox(height: 8),
            Text(
              'No Image Selected',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    bool isTablet = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(
          color: Colors.white,
          fontSize: isTablet ? 18 : 16,
        ),
        decoration: InputDecoration(
          hintText: hint,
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
        
        child: Stack(
          children: [
           
           
            // Main content
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: size.height - MediaQuery.of(context).padding.top - MediaQuery.of(context).padding.bottom,
                  ),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? size.width * 0.15 : 24.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: isSmallScreen ? 15 : 20),
                          // Back button
                          
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 100 : 80),
                          // Title
                          Text(
                            'Add Book',
                            style: TextStyle(
                              fontSize: isTablet ? 48 : isSmallScreen ? 30 : 40,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 56 : isTablet ? 100 : 80),
                          
                          // Form fields
                          _buildTextField(
                            controller: titleController,
                            hint: 'Book Title',
                            isTablet: isTablet,
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          _buildTextField(
                            controller: authorController,
                            hint: 'Author Name',
                            isTablet: isTablet,
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          // Genre Dropdown
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: DropdownButtonFormField<String>(
                              value: selectedGenre,
                              dropdownColor: Colors.black,
                              hint: Text(
                                'Select Genre',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: isTablet ? 18 : 16,
                                ),
                              ),
                              items: categories.map((String category) {
                                return DropdownMenuItem<String>(
                                  value: category,
                                  child: Text(
                                    category,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isTablet ? 18 : 16,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedGenre = value;
                                });
                              },
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 24 : 20,
                                  vertical: isTablet ? 22 : 18,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          _buildTextField(
                            controller: descriptionController,
                            hint: 'Book Description',
                            maxLines: 5,
                            isTablet: isTablet,
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          _buildTextField(
                            controller: priceController,
                            hint: 'Price (PKR)',
                            keyboardType: TextInputType.number,
                            isTablet: isTablet,
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          _buildTextField(
                            controller: stockQuantityController,
                            hint: 'Stock Quantity',
                            keyboardType: TextInputType.number,
                            isTablet: isTablet,
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          // Release Date Picker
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
                              onTap: () => _selectDate(context),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 24 : 20,
                                  vertical: isTablet ? 22 : 18,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      releaseDate == null
                                          ? 'Select Release Date'
                                          : DateFormat('yyyy-MM-dd').format(releaseDate!),
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: isTablet ? 18 : 16,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    Icon(
                                      Icons.calendar_today,
                                      color: Colors.white70,
                                      size: isTablet ? 28 : 24,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          // Bestseller Checkbox
                          Row(
                            children: [
                              Checkbox(
                                value: isBestseller,
                                onChanged: (value) {
                                  setState(() {
                                    isBestseller = value ?? false;
                                  });
                                },
                                activeColor: Colors.green,
                              ),
                              Text(
                                'Mark as Bestseller',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isTablet ? 18 : 16,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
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
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Select Cover Image',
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
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          // Image Preview
                          Center(child: _buildImagePreview()),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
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
                              onPressed: uploading ? null : uploadCloudinary,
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
                              child: uploading
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Uploading...',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontFamily: 'Poppins',
                                            fontSize: isTablet ? 20 : 17,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      'Upload Image',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'Poppins',
                                        fontSize: isTablet ? 20 : 17,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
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
                              onPressed: addingBook ? null : addBook,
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
                              child: addingBook
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Adding Book...',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontFamily: 'Poppins',
                                            fontSize: isTablet ? 20 : 17,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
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
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                          
                          // Show Book Button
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
                                    builder: (context) => const ShowBooks(),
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
                                'Show Books',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                  fontSize: isTablet ? 20 : 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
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