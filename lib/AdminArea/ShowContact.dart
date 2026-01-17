import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:bookapp/AdminArea/DrawerPage.dart';

class ShowContact extends StatefulWidget {
  const ShowContact({Key? key}) : super(key: key);

  @override
  _ShowContactState createState() => _ShowContactState();
}

class _ShowContactState extends State<ShowContact> {
  final CollectionReference contactCollection = 
      FirebaseFirestore.instance.collection('ContactMessages');

  // Delete function
  Future<void> _deleteContact(String docId, String name) async {
    try {
      // Show confirmation dialog
      bool? shouldDelete = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2D2D2B),
            title: const Text(
              'Delete Contact Message',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'Are you sure you want to delete message from "$name"?',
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
        await contactCollection.doc(docId).delete();

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Message from "$name" deleted successfully'),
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
            content: Text('Error deleting message: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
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
                    'Contact Messages',
                    style: TextStyle(
                      fontSize: isTablet ? 48 : isSmallScreen ? 30 : 40,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 20 : isTablet ? 50 : 40),
                  // StreamBuilder for contact messages
                  StreamBuilder<QuerySnapshot>(
                    stream: contactCollection.snapshots(),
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
                            "No contact messages found",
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
                            DataColumn(label: Text('ID')),
                            DataColumn(label: Text('Name')),
                            DataColumn(label: Text('Email')),
                            DataColumn(label: Text('Phone')),
                            DataColumn(label: Text('Message')),
                            DataColumn(label: Text('Created At')),
                            DataColumn(label: Text('Delete')),
                          ],
                          rows: docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final docId = doc.id;
                            final name = data['name'] ?? 'Unknown';

                            return DataRow(
                              cells: [
                                // ID
                                DataCell(Text(data['contactId'].toString())),
                                // Name
                                DataCell(Text(name)),
                                // Email
                                DataCell(Text(data['email'] ?? '')),
                                // Phone
                                DataCell(Text(data['phone'] ?? '')),
                                // Message
                                DataCell(
                                  Container(
                                    constraints: BoxConstraints(maxWidth: 200),
                                    child: Text(
                                      data['message'] ?? '',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                    ),
                                  ),
                                ),
                                // Created At
                                DataCell(
                                  Text(
                                    '${data['createdDate'] ?? ''} ${data['createdTime'] ?? ''}',
                                  ),
                                ),
                                // Delete Button
                                DataCell(
                                  IconButton(
                                    onPressed: () => _deleteContact(docId, name),
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Delete Message',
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
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF616161), Color(0xFF494949)],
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
      drawer:  DrawerPage(),
    );
  }
}