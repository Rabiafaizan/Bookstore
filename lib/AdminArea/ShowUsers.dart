import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:bookapp/AdminArea/DrawerPage.dart';

class ShowUsers extends StatefulWidget {
  const ShowUsers({Key? key}) : super(key: key);

  @override
  _ShowUsersState createState() => _ShowUsersState();
}

class _ShowUsersState extends State<ShowUsers> {
  final CollectionReference usersCollection =
      FirebaseFirestore.instance.collection('Users'); // 🔹 Users collection

  // Delete User Function
  Future<void> _deleteUser(String docId, String name) async {
    try {
      bool? shouldDelete = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2D2D2B),
            title: const Text(
              'Delete User',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'Are you sure you want to delete user "$name"?',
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
        await usersCollection.doc(docId).delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('User "$name" deleted successfully'),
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
            content: Text('Error deleting user: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  String getRoleName(String role) {
    switch (role) {
      case "1":
        return "Admin";
      case "2":
        return "Customer";
      case "3":
        return "Employee";
      default:
        return "Unknown";
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final isSmallScreen = size.height < 700;

    return Scaffold(
      backgroundColor: const Color(0xFF141413),
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFF141413),
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white, size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      body: SafeArea(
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
                  'Users',
                  style: TextStyle(
                    fontSize: isTablet ? 48 : isSmallScreen ? 30 : 40,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),

                // 🔹 StreamBuilder for Users
                StreamBuilder<QuerySnapshot>(
                  stream: usersCollection.snapshots(),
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
                          "No users found",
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
                          DataColumn(label: Text('Profile')),
                          DataColumn(label: Text('Name')),
                          DataColumn(label: Text('Email')),
                          DataColumn(label: Text('Role')),
                          DataColumn(label: Text('Created At')),
                          DataColumn(label: Text('Delete')),
                        ],
                        rows: docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final docId = doc.id;
                          final name = data['name'] ?? 'Unknown';

                          return DataRow(
                            cells: [
                              // Profile Pic
                              DataCell(
                                CircleAvatar(
                                  backgroundImage: data['profilePicture'] != null &&
                                          data['profilePicture'].toString().isNotEmpty
                                      ? NetworkImage(data['profilePicture'])
                                      : null,
                                  radius: 20,
                                  child: data['profilePicture'] == null ||
                                          data['profilePicture'].toString().isEmpty
                                      ? const Icon(Icons.person, color: Colors.white)
                                      : null,
                                ),
                              ),
                              DataCell(Text(name)),
                              DataCell(Text(data['email'] ?? '')),
                              DataCell(Text(getRoleName(data['role'] ?? ''))),
                              DataCell(Text(data['createdAt']?.toString() ?? '')),
                              DataCell(
                                IconButton(
                                  onPressed: () =>
                                      _deleteUser(docId, name),
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Delete User',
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
                SizedBox(height: isSmallScreen ? 20 : isTablet ? 40 : 30),
              ],
            ),
          ),
        ),
      ),
      drawer: DrawerPage(),
    );
  }
}
