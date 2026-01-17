import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminOrderManagementPage extends StatefulWidget {
  const AdminOrderManagementPage({Key? key}) : super(key: key);

  @override
  _AdminOrderManagementPageState createState() => _AdminOrderManagementPageState();
}

class _AdminOrderManagementPageState extends State<AdminOrderManagementPage> {
  final _searchController = TextEditingController();
  String _selectedStatus = 'All';
  bool _isLoading = false;
  String? _error;

  final List<String> _statusOptions = [
    'All',
    'Pending',
    'Payment Verification Pending',
    'Confirmed',
    'Shipped',
    'Delivered',
  ];

  // Define status hierarchy (delivered orders cannot go backward)
  final Map<String, int> _statusHierarchy = {
    'Pending': 0,
    'Payment Verification Pending': 1,
    'Confirmed': 2,
    'Shipped': 3,
    'Delivered': 4,
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Check if status change is allowed
  bool _isStatusChangeAllowed(String currentStatus, String newStatus) {
    // Get hierarchy levels
    int currentLevel = _statusHierarchy[currentStatus] ?? 0;
    int newLevel = _statusHierarchy[newStatus] ?? 0;
    
    // If order is delivered, no status change allowed
    if (currentStatus == 'Delivered') {
      return false;
    }
    
    // Allow forward movement or staying at same level
    return newLevel >= currentLevel;
  }

  // Get allowed status options for current order status
  List<String> _getAllowedStatusOptions(String currentStatus) {
    if (currentStatus == 'Delivered') {
      return ['Delivered']; // Only delivered option for delivered orders
    }
    
    int currentLevel = _statusHierarchy[currentStatus] ?? 0;
    List<String> allowedStatuses = [];
    
    _statusOptions.where((status) => status != 'All').forEach((status) {
      int statusLevel = _statusHierarchy[status] ?? 0;
      if (statusLevel >= currentLevel) {
        allowedStatuses.add(status);
      }
    });
    
    return allowedStatuses;
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus, List<dynamic> items) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Update order status
      await FirebaseFirestore.instance.collection('Orders').doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order status updated to $newStatus'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error updating status: ${e.toString()}';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update order: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    final date = timestamp.toDate();
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _buildPaymentDetails(BuildContext context, Map<String, dynamic> order) {
    final paymentDetails = order['paymentDetails'] as Map<String, dynamic>?;
    final isTablet = MediaQuery.of(context).size.width > 600;

    if (paymentDetails == null || paymentDetails.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          'Payment Details',
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: isTablet ? 20 : 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ...paymentDetails.entries.map((entry) {
          String displayKey = _getDisplayKey(entry.key);
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: isTablet ? 120 : 100,
                  child: Text(
                    '$displayKey:',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: isTablet ? 14 : 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value?.toString() ?? 'N/A',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: isTablet ? 14 : 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  String _getDisplayKey(String key) {
    switch (key) {
      case 'bankName':
        return 'Bank Name';
      case 'accountHolder':
        return 'Account Holder';
      case 'transactionId':
        return 'Transaction ID';
      case 'accountNumber':
        return 'Account Number';
      case 'accountTitle':
        return 'Account Title';
      case 'cnic':
        return 'CNIC';
      default:
        return key;
    }
  }

  void _showOrderDetailsDialog(Map<String, dynamic> order) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final items = order['items'] as List<dynamic>? ?? [];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF0F0F0F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
            maxWidth: isTablet ? 600 : double.infinity,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Order #${order['orderId']}',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: isTablet ? 22 : 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Order Date', _formatTimestamp(order['createdAt']), isTablet),
                      _buildInfoRow('Status', order['status'] ?? 'Pending', isTablet,
                          valueColor: _getStatusColor(order['status'] ?? 'Pending')),
                      _buildInfoRow('Payment Method', order['paymentMethod'] ?? 'N/A', isTablet),
                      _buildInfoRow('Subtotal', 'Rs ${(order['totalAmount'] ?? 0.0).toStringAsFixed(2)}', isTablet,
                          valueColor: Colors.green.shade400),
                      _buildInfoRow('Delivery Charges', 'Rs ${(order['deliveryCharge'] ?? 0.0).toStringAsFixed(2)}', isTablet,
                          valueColor: Colors.green.shade400),
                      _buildInfoRow('Final Total', 'Rs ${(order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toStringAsFixed(2)}', isTablet,
                          valueColor: Colors.green.shade400),
                      
                      _buildPaymentDetails(context, order),
                      
                      const SizedBox(height: 16),
                      Text(
                        'Shipping Information',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: isTablet ? 20 : 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Name', order['userName'] ?? 'N/A', isTablet),
                      _buildInfoRow('Phone', order['userPhone'] ?? 'N/A', isTablet),
                      _buildInfoRow('Address', order['userAddress'] ?? 'N/A', isTablet),
                      
                      const SizedBox(height: 16),
                      Text(
                        'Order Items (${items.length})',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: isTablet ? 20 : 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      ...items.map((item) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(
                                imageUrl: item['coverImage'] ?? '',
                                width: isTablet ? 60 : 50,
                                height: isTablet ? 90 : 75,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  width: isTablet ? 60 : 50,
                                  height: isTablet ? 90 : 75,
                                  color: Colors.white.withOpacity(0.1),
                                  child: const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  width: isTablet ? 60 : 50,
                                  height: isTablet ? 90 : 75,
                                  color: Colors.white.withOpacity(0.1),
                                  child: const Icon(Icons.book, color: Colors.white54, size: 30),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['title'] ?? 'Unknown',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: isTablet ? 16 : 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    item['author'] ?? 'Unknown',
                                    style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                                  ),
                                  Text(
                                    'Qty: ${item['quantity'] ?? 0}',
                                    style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                                  ),
                                  Text(
                                    'Rs ${((item['price'] ?? 0.0) * (item['quantity'] ?? 0)).toStringAsFixed(2)}',
                                    style: GoogleFonts.inter(
                                      color: Colors.green.shade400,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )).toList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'payment verification pending':
        return Colors.amber;
      case 'confirmed':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildInfoRow(String label, String value, bool isTablet, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: isTablet ? 120 : 100,
            child: Text(
              '$label:',
              style: GoogleFonts.poppins(
                color: Colors.white70,
                fontSize: isTablet ? 14 : 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                color: valueColor ?? Colors.white,
                fontSize: isTablet ? 14 : 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _buildOrderQuery() {
    return FirebaseFirestore.instance
        .collection('Orders')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  List<QueryDocumentSnapshot> _filterOrders(List<QueryDocumentSnapshot> orders) {
    // First filter by status
    List<QueryDocumentSnapshot> filteredOrders = orders;
    
    if (_selectedStatus != 'All') {
      filteredOrders = orders.where((doc) {
        final order = doc.data() as Map<String, dynamic>;
        return order['status'] == _selectedStatus;
      }).toList();
    }
    
    // Then filter by search term
    if (_searchController.text.isEmpty) {
      return filteredOrders;
    }
    
    final searchTerm = _searchController.text.toLowerCase().trim();
    return filteredOrders.where((doc) {
      final order = doc.data() as Map<String, dynamic>;
      final orderId = doc.id.toLowerCase();
      final userName = (order['userName'] ?? '').toString().toLowerCase();
      final userPhone = (order['userPhone'] ?? '').toString().toLowerCase();
      
      return orderId.contains(searchTerm) || 
             userName.contains(searchTerm) || 
             userPhone.contains(searchTerm);
    }).toList();
  }

  Widget _buildOrderCard(QueryDocumentSnapshot orderDoc) {
    final order = orderDoc.data() as Map<String, dynamic>;
    order['orderId'] = orderDoc.id;
    final isTablet = MediaQuery.of(context).size.width > 600;
    final currentStatus = order['status'] ?? 'Pending';
    final allowedStatuses = _getAllowedStatusOptions(currentStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Order #${order['orderId']}',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: isTablet ? 16 : 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showOrderDetailsDialog(order),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'View Details',
                    style: GoogleFonts.poppins(
                      color: Colors.blue,
                      fontSize: isTablet ? 14 : 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildInfoRow('Date', _formatTimestamp(order['createdAt']), isTablet),
          _buildInfoRow('Customer', order['userName'] ?? 'N/A', isTablet),
          _buildInfoRow('Status', order['status'] ?? 'Pending', isTablet,
              valueColor: _getStatusColor(order['status'] ?? 'Pending')),
          _buildInfoRow('Total', 'Rs ${(order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toStringAsFixed(2)}', isTablet,
              valueColor: Colors.green.shade400),
          const SizedBox(height: 12),
          
          // Status Update Dropdown with restrictions
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: currentStatus == 'Delivered' 
                  ? Colors.green.withOpacity(0.1) 
                  : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: currentStatus == 'Delivered' 
                    ? Colors.green.withOpacity(0.3)
                    : Colors.white.withOpacity(0.1),
              ),
            ),
            child: Column(
              children: [
                DropdownButton<String>(
                  value: currentStatus,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF212121),
                  underline: const SizedBox.shrink(),
                  items: allowedStatuses.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(
                        status,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: isTablet ? 14 : 12,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: _isLoading || currentStatus == 'Delivered' ? null : (value) {
                    if (value != null && value != currentStatus) {
                      if (_isStatusChangeAllowed(currentStatus, value)) {
                        _updateOrderStatus(order['orderId'], value, order['items'] ?? []);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Cannot change status from $currentStatus to $value'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                ),
                if (currentStatus == 'Delivered') ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Order completed',
                          style: GoogleFonts.poppins(
                            color: Colors.green,
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: _buildOrderQuery(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.blue)
          );
        }

        // Error state
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 8),
                Text(
                  'Error loading orders',
                  style: GoogleFonts.inter(
                    color: Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  snapshot.error.toString(),
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade300,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => setState(() {}), // Trigger rebuild
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('Retry', style: GoogleFonts.poppins()),
                ),
              ],
            ),
          );
        }

        final orders = snapshot.data?.docs ?? [];
        final filteredOrders = _filterOrders(orders);

        // Empty state
        if (filteredOrders.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: Colors.white30,
                ),
                const SizedBox(height: 16),
                Text(
                  _searchController.text.isEmpty ? 'No orders found' : 'No orders match your search',
                  style: GoogleFonts.inter(
                    color: Colors.white70,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_searchController.text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Try searching with different keywords',
                    style: GoogleFonts.poppins(
                      color: Colors.white10,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredOrders.length,
          itemBuilder: (context, index) => _buildOrderCard(filteredOrders[index]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final user = FirebaseAuth.instance.currentUser;

    // Check if user is logged in, else show LoginPage
    if (user == null) {
      return const LoginPage();
    }

    return Scaffold(
      backgroundColor: Color(0xFF0F0F0F),
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(isTablet ? 90 : 80),
        child: ClipPath(
          clipper: _CurvedBottomClipper(),
          child: AppBar(
            backgroundColor: const Color(0xFF212121),
            elevation: 0,
            scrolledUnderElevation: 0,
            automaticallyImplyLeading: false,
             leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.white, size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
            title: Text(
              'Admin Order Management',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Refresh Orders',
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F0F0F),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isTablet ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: (isTablet ? 90 : 80) + MediaQuery.of(context).padding.top + 20),
              
              // Search and Filter
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Search & Filter Orders',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: isTablet ? 20 : 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (_isLoading)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.blue,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by Order ID, Customer Name, or Phone',
                        hintStyle: GoogleFonts.poppins(color: Colors.white54),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear, color: Colors.white54),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.search, color: Colors.blue),
                              onPressed: () => setState(() {}),
                            ),
                          ],
                        ),
                      ),
                      style: GoogleFonts.poppins(color: Colors.white),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: DropdownButton<String>(
                        value: _selectedStatus,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF212121),
                        underline: const SizedBox.shrink(),
                        items: _statusOptions.map((status) {
                          return DropdownMenuItem(
                            value: status,
                            child: Text(
                              status,
                              style: GoogleFonts.poppins(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedStatus = value!;
                          });
                        },
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: GoogleFonts.poppins(
                                  color: Colors.red,
                                  fontSize: isTablet ? 14 : 12,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _error = null),
                              icon: const Icon(Icons.close, color: Colors.red, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Orders List
              _buildOrdersStream(),
            ],
          ),
        ),
      ),
      drawer: DrawerPage(),
    );
  }
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 20);
    path.quadraticBezierTo(
      size.width / 2,
      size.height,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}