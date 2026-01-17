import 'dart:math';
import 'package:bookapp/AdminArea/AddBook.dart';
import 'package:bookapp/AdminArea/AdminDashboardPage.dart';
import 'package:bookapp/AdminArea/AdminOrderManagementPage.dart';
import 'package:bookapp/AdminArea/MainCategory.dart';
import 'package:bookapp/AdminArea/ShowBooks.dart';
import 'package:bookapp/AdminArea/ShowContact.dart';
import 'package:bookapp/AdminArea/ShowMainCate.dart';
import 'package:bookapp/AdminArea/ShowReviews.dart';
import 'package:bookapp/AdminArea/ShowUsers.dart';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DrawerPage extends StatefulWidget {
  @override
  _DrawerPageState createState() => _DrawerPageState();
}

class _DrawerPageState extends State<DrawerPage> {
  String adminName = 'Loading...';
  String adminEmail = 'Loading...';
  String adminProfilePicture = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  // Admin data load karne ka function
  Future<void> _loadAdminData() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        // Firestore se admin data fetch karenge
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(currentUser.email)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            adminName = userData['name'] ?? 'Admin User';
            adminEmail = currentUser.email ?? 'No Email';
            adminProfilePicture = userData['profilePicture'] ?? '';
            isLoading = false;
          });
        } else {
          // Agar Firestore mein data nahi hai to Firebase Auth se email le lenge
          setState(() {
            adminName = currentUser.displayName ?? 'Admin User';
            adminEmail = currentUser.email ?? 'No Email';
            adminProfilePicture = currentUser.photoURL ?? '';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          adminName = 'Not Logged In';
          adminEmail = 'Please login';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading admin data: $e');
      setState(() {
        adminName = 'Error Loading';
        adminEmail = 'Try again';
        isLoading = false;
      });
    }
  }

  // Direct Logout function - No dialog, direct navigation
  Future<void> _logout() async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Center(
            child: CircularProgressIndicator(color: Colors.red),
          );
        },
      );
      
      // Firebase se logout
      await FirebaseAuth.instance.signOut();
      
      // Loading dialog close karo
      Navigator.of(context).pop();
      
      // Direct login page pe bhejo - saare routes clear kar ke
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => LoginPage()),
        (Route<dynamic> route) => false,
      );
      
    } catch (e) {
      // Agar error hai to loading dialog close karo
      Navigator.of(context).pop();
      
      print('Logout error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed! Please try again.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // Alternative logout methods agar upar wala work nhi kare
  
  // Method 1: Simple and direct
  Future<void> _logoutSimple() async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LoginPage()),
      (route) => false,
    );
  }
  
  // Method 2: With context check
  Future<void> _logoutWithCheck() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      print('Logout error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF141413), Color(0xFF141413)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            currentAccountPicture: isLoading
                ? CircleAvatar(
                    backgroundColor: Colors.white,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                    ),
                  )
                : adminProfilePicture.isNotEmpty
                    ? CircleAvatar(
                        backgroundColor: Colors.white,
                        backgroundImage: NetworkImage(adminProfilePicture),
                        onBackgroundImageError: (exception, stackTrace) {
                          print('Profile image load error: $exception');
                        },
                        child: adminProfilePicture.isEmpty
                            ? Icon(
                                Icons.admin_panel_settings,
                                size: 50,
                                color: Colors.black,
                              )
                            : null,
                      )
                    : CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.admin_panel_settings,
                          size: 50,
                          color: Colors.black,
                        ),
                      ),
            accountName: Text(
              adminName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            accountEmail: Text(
              adminEmail,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
            otherAccountsPictures: [
              IconButton(
                icon: Icon(Icons.refresh, color: Colors.white70),
                onPressed: () {
                  setState(() {
                    isLoading = true;
                  });
                  _loadAdminData();
                },
              ),
            ],
          ),

          ListTile(
            leading: Icon(Icons.dashboard, color: Colors.black),
            title: Text('Dashboard'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => AdminDashboardPage()));
            },
          ),
             ListTile(
            leading: Icon(Icons.list_rounded, color: Colors.black),
            title: Text('Show Users'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => ShowUsers()));
            },
          ),
          ListTile(
            leading: Icon(Icons.add, color: Colors.black),
            title: Text('Add Main category'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => Maincategory()));
            },
          ),
          ListTile(
            leading: Icon(Icons.list_rounded, color: Colors.black),
            title: Text('Show Main Category'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => ShowMainCate()));
            },
          ),
          ListTile(
            leading: Icon(Icons.add, color: Colors.black),
            title: Text('Add Book'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => AddBook()));
            },
          ),
          ListTile(
            leading: Icon(Icons.list_rounded, color: Colors.black),
            title: Text('Show Books'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => ShowBooks()));
            },
          ),
          ListTile(
            leading: Icon(Icons.shopping_cart, color: Colors.black),
            title: Text('Order List'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => AdminOrderManagementPage()));
            },
          ),
          ListTile(
            leading: Icon(Icons.contact_page, color: Colors.black),
            title: Text('Contact List'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => ShowContact()));
            },
          ),
          ListTile(
            leading: Icon(Icons.list_rounded, color: Colors.black),
            title: Text('Show Reviews'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (context) => ShowReviews()));
            },
          ),
          Divider(),
          
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text('Logout'),
            onTap: () {
              Navigator.pop(context); 
              _logout(); 
            },
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.logout, color: Colors.red),
              SizedBox(width: 10),
              Text(
                'Logout Confirmation',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Are you sure you want to logout?',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 10),
              Text(
                'You will need to login again to access admin features.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Logout',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(); 
                _logout(); // Main logout method
              
              },
            ),
          ],
        );
      },
    );
  }
}