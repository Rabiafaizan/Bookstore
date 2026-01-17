import 'package:bookapp/UserArea/CartPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/WishlistPage.dart';
import 'package:bookapp/UserArea/custom_bottom_navigation.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:intl/intl.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({Key? key}) : super(key: key);

  @override
  _ContactPageState createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController messageController = TextEditingController();
  
  final CollectionReference contactCollection = 
      FirebaseFirestore.instance.collection('ContactMessages');
  
  bool isSubmitting = false;
  
  // Validation functions
  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your name';
    }
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return 'Name should contain only letters';
    }
    return null;
  }

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    if (!RegExp(r'^\d{11}$').hasMatch(value)) {
      return 'Phone number must be exactly 11 digits';
    }
    return null;
  }

  String? validateMessage(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your message';
    }
    if (value.trim().length < 10) {
      return 'Message must be at least 10 characters long';
    }
    return null;
  }

  Future<void> submitContactForm() async {
    String? nameError = validateName(nameController.text);
    String? emailError = validateEmail(emailController.text);
    String? phoneError = validatePhone(phoneController.text);
    String? messageError = validateMessage(messageController.text);

    if (nameError != null || emailError != null || phoneError != null || messageError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nameError ?? emailError ?? phoneError ?? messageError ?? 'Please fill all fields correctly'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      QuerySnapshot snapshot = await contactCollection.get();
      int nextId = snapshot.docs.length + 1;

      await contactCollection.add({
        'contactId': nextId,
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'phone': phoneController.text.trim(),
        'message': messageController.text.trim(),
        'createdDate': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'createdTime': DateFormat('HH:mm:ss').format(DateTime.now()),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Message Sent Successfully'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );

      // Clear form
      nameController.clear();
      emailController.clear();
      phoneController.clear();
      messageController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }
  int _currentBottomIndex = 4;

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
       
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: size.height -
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
                          SizedBox(height: isSmallScreen ? 15 : 20),
                          Text(
                            'Contact Us',
                            style: TextStyle(
                              fontSize: isTablet ? 48 : isSmallScreen ? 30 : 40,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(
                            height: isSmallScreen ? 56 : isTablet ? 100 : 80,
                          ),
                          // Name Field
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
                              controller: nameController,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Your Name',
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
                            height: isSmallScreen ? 20 : isTablet ? 50 : 40,
                          ),
                          // Email Field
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
                              controller: emailController,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Your Email',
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
                            height: isSmallScreen ? 20 : isTablet ? 50 : 40,
                          ),
                          // Phone Field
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
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Phone Number (11 digits)',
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
                            height: isSmallScreen ? 20 : isTablet ? 50 : 40,
                          ),
                          // Message Field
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
                              controller: messageController,
                              maxLines: 5,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Your Message',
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
                            height: isSmallScreen ? 20 : isTablet ? 50 : 40,
                          ),
                          // Submit Button
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF616161), Color(0xFF494949)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ElevatedButton(
                              onPressed: isSubmitting ? null : submitContactForm,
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
                                isSubmitting ? 'Submitting...' : 'Send Message',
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
                            height: isSmallScreen ? 20 : isTablet ? 50 : 40,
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
   bottomNavigationBar: CustomBottomNavigation(
            currentIndex: _currentBottomIndex,
            items: AppNavigationItems.getMainNavItems(),
            onTap: (index) {
              setState(() {
                _currentBottomIndex = index;
              });

              switch (index) {
                case 0: // Home
                   Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const Home()),
        );
                  break;

                case 1: // Wishlist
                         Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WishlistPage()),
        );
                  
                  break;

                case 2: // Cart
                  Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartPage()),
        );
                  break;

                case 3: // Profile
                   Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const UserProfilePage()),
        );
                  break;

                   case 4: // contact
    // Already on contact
    //      
                  break;
              }
            },
          )
    );
  }
}