import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/OrderHistoryPage.dart';
import 'package:bookapp/UserArea/OrderTrackingPage.dart';
import 'package:bookapp/UserArea/WishlistPage.dart';
import 'package:bookapp/UserArea/custom_bottom_navigation.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/Authentication/UserRegisterPage.dart';
import 'UpdateProfilePage.dart'; // Add your update profile page import
import 'CartPage.dart'; // Add your cart page import

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({Key? key}) : super(key: key);

  @override
  _UserProfilePageState createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  String userName = "Guest";
  String profilePictureUrl = 'assets/Images/Default.jpg';
  bool isLoading = true;
  User? currentUser;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // Get greeting based on time
  String getGreeting() {
    int hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return "Good Morning";
    } else if (hour >= 12 && hour < 17) {
      return "Good Afternoon";
    } else if (hour >= 17 && hour < 20) {
      return "Good Evening";
    } else {
      return "Good Night";
    }
  }

  // Fetch user data from Firestore
  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    setState(() {
      currentUser = user;
    });

    if (user != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection("Users")
            .doc(user.email)
            .get();
        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            userName = userData['name'] ?? "Guest";
            profilePictureUrl = userData['profilePicture'] ?? profilePictureUrl;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      } catch (e) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching user data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Handle logout
  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      setState(() {
        userName = "Guest";
        profilePictureUrl = 'assets/Images/Default.jpg';
        currentUser = null;
      });
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logged out successfully'),
          backgroundColor: Colors.black,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error logging out: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
   int _currentBottomIndex = 3;

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (iconColor ?? Colors.blue).withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: iconColor ?? Colors.blue,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: textColor ?? Colors.white,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.white70,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  // Build content for logged-in user
  Widget _buildLoggedInContent() {
    return Column(
      children: [
        // Profile Header
        Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Profile Picture with greeting
              Row(
                children: [
                  // Profile Picture
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.shade300.withOpacity(0.3),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: isLoading
                        ? CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.grey[700],
                            child: const CircularProgressIndicator(strokeWidth: 2),
                          )
                        : CircleAvatar(
                            radius: 40,
                            backgroundImage: profilePictureUrl.startsWith('assets')
                                ? AssetImage(profilePictureUrl) as ImageProvider
                                : NetworkImage(profilePictureUrl),
                            backgroundColor: Colors.grey[700],
                          ),
                  ),
                  const SizedBox(width: 20),
                  // Greeting and Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getGreeting(),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Colors.white70,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userName,
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentUser?.email ?? '',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.white60,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Profile Options
        _buildProfileOption(
          icon: Icons.edit_outlined,
          title: 'Update Profile',
          iconColor: Colors.blue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UpdateProfilePage(
                  currentName: userName,
                  currentProfilePicture: profilePictureUrl,
                ),
              ),
            ).then((_) => _fetchUserData());
          },
        ),

        _buildProfileOption(
          icon: Icons.shopping_cart_outlined,
          title: 'View Cart',
          iconColor: Colors.green,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartPage()),
            );
          },
        ),

        _buildProfileOption(
          icon: Icons.history_outlined,
          title: 'Order History',
          iconColor: Colors.orange,
          onTap: () {
           Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryPage()),
            );
          },
        ),

        _buildProfileOption(
          icon: Icons.track_changes_outlined,
          title: 'Track Orders',
          iconColor: Colors.purple,
          onTap: () {
           Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderTrackingPage()),
            );
          },
        ),

        // _buildProfileOption(
        //   icon: Icons.lock_outline,
        //   title: 'Change Password',
        //   iconColor: Colors.cyan,
        //   onTap: () {
        //     // Navigate to change password
        //     print('Change Password tapped');
        //   },
        // ),

        const SizedBox(height: 30),

        // Logout Button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    backgroundColor: const Color(0xFF1E1E1E),
                    title: Text(
                      'Logout',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                    content: Text(
                      'Are you sure you want to logout?',
                      style: GoogleFonts.poppins(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(color: Colors.white70),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _logout();
                        },
                        child: Text(
                          'Logout',
                          style: GoogleFonts.poppins(color: Colors.red),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Logout',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Build content for guest user
  Widget _buildGuestContent() {
    return Column(
      children: [
        const SizedBox(height: 40),
        
        // Guest Icon
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.1),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 2,
            ),
          ),
          child: Icon(
            Icons.person_outline,
            size: 80,
            color: Colors.white.withOpacity(0.7),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          'Welcome, Guest!',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Please login to access your profile',
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: Colors.white70,
            fontWeight: FontWeight.w400,
          ),
        ),

        const SizedBox(height: 40),

        // Login Button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ).then((_) => _fetchUserData());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 3,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.login, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Login',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Register Button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserRegisterPage()),
              ).then((_) => _fetchUserData());
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_add, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Create Account',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 40),

        // Guest Options (Limited)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                Icons.info_outline,
                color: Colors.white70,
                size: 24,
              ),
              const SizedBox(height: 12),
              Text(
                'Login Benefits',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '• Save your favorite books\n• Track your orders\n• Access order history\n• Personalized recommendations',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F0F),
        elevation: 0,
          automaticallyImplyLeading: false,

        title: Text(
          'Profile',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchUserData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: currentUser != null 
                ? _buildLoggedInContent() 
                : _buildGuestContent(),
          ),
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
               /// already iIn
                  break;
                   case 4: // contact
          Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ContactPage()),
              );
                  break;
              }
            },
          )
    );
  }
}