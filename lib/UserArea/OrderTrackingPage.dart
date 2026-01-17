import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OrderTrackingPage extends StatefulWidget {
  final String? orderId;

  const OrderTrackingPage({Key? key, this.orderId}) : super(key: key);

  @override
  _OrderTrackingPageState createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  final _orderIdController = TextEditingController();
  Map<String, dynamic>? _orderData;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.orderId != null) {
      _orderIdController.text = widget.orderId!;
      _trackOrder();
    }
  }

  Future<void> _trackOrder() async {
    final orderId = _orderIdController.text.trim();
    if (orderId.isEmpty) {
      setState(() {
        _error = 'Please enter a valid order ID';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _orderData = null;
    });

    try {
      final orderDoc = await FirebaseFirestore.instance
          .collection('Orders')
          .doc(orderId)
          .get();

      if (!orderDoc.exists) {
        setState(() {
          _error = 'Order not found. Please check your order ID.';
        });
        return;
      }

      final orderData = orderDoc.data() as Map<String, dynamic>;
      orderData['orderId'] = orderDoc.id; // Ensure orderId is included

      // Check if user owns this order
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && orderData['userId'] != user.uid) {
        setState(() {
          _error = 'You can only track your own orders.';
        });
        return;
      }

      setState(() {
        _orderData = orderData;
      });
    } catch (e) {
      setState(() {
        _error = 'Error tracking order: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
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
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  List<String> _getOrderSteps() {
    return [
      'Pending',
      'Payment Verification Pending',
      'Confirmed',
      'Shipped',
      'Delivered',
    ];
  }

  int _getCurrentStepIndex(String status) {
    final steps = _getOrderSteps();
    final index = steps.indexWhere(
      (step) => step.toLowerCase() == status.toLowerCase(),
    );
    return index >= 0 ? index : 0;
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    final date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildPaymentDetails(Map<String, dynamic> order) {
    final paymentDetails = order['paymentDetails'] as Map<String, dynamic>?;
    if (paymentDetails == null || paymentDetails.isEmpty) {
      return const SizedBox.shrink();
    }

    final isTablet = MediaQuery.of(context).size.width > 600;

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
          String displayKey = entry.key;
          if (entry.key == 'bankName') displayKey = 'Bank Name';
          if (entry.key == 'accountHolder') displayKey = 'Account Holder';
          if (entry.key == 'transactionId') displayKey = 'Transaction ID';
          if (entry.key == 'accountNumber') displayKey = 'Account Number';
          if (entry.key == 'accountTitle') displayKey = 'Account Title';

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
                    entry.value.toString(),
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

  Widget _buildTrackingSteps() {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final steps = _getOrderSteps();
    final currentIndex = _getCurrentStepIndex(_orderData!['status']);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Progress',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: isTablet ? 20 : 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          Column(
            children: steps.asMap().entries.map((entry) {
              final index = entry.key;
              final step = entry.value;
              final isCompleted = index <= currentIndex;
              final isCurrent = index == currentIndex;
              final isLast = index == steps.length - 1;

              return Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: isTablet ? 40 : 32,
                        height: isTablet ? 40 : 32,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? _getStatusColor(step)
                              : Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCurrent
                                ? _getStatusColor(step)
                                : Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          isCompleted
                              ? (step == 'Delivered'
                                    ? Icons.check_circle
                                    : step == 'Payment Verification Pending'
                                    ? Icons.payment
                                    : Icons.check)
                              : (step == 'Pending'
                                    ? Icons.hourglass_empty
                                    : step == 'Payment Verification Pending'
                                    ? Icons.payment
                                    : step == 'Confirmed'
                                    ? Icons.assignment_turned_in
                                    : step == 'Shipped'
                                    ? Icons.local_shipping
                                    : Icons.home),
                          color: isCompleted ? Colors.white : Colors.white54,
                          size: isTablet ? 20 : 16,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step,
                              style: GoogleFonts.inter(
                                color: isCompleted
                                    ? Colors.white
                                    : Colors.white70,
                                fontSize: isTablet ? 16 : 14,
                                fontWeight: isCompleted
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Current Status',
                                style: GoogleFonts.poppins(
                                  color: _getStatusColor(step),
                                  fontSize: isTablet ? 12 : 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!isLast) ...[
                    const SizedBox(height: 8),
                    Container(
                      margin: EdgeInsets.only(left: isTablet ? 20 : 16),
                      width: 2,
                      height: 32,
                      color: isCompleted
                          ? _getStatusColor(step).withOpacity(0.5)
                          : Colors.white.withOpacity(0.2),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetails() {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final items = _orderData!['items'] as List<dynamic>;

    return Column(
      children: [
        // Order Info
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
              Text(
                'Order Information',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                'Order ID',
                _orderData!['orderId'] ?? 'N/A',
                isTablet,
              ),
              _buildInfoRow(
                'Order Date',
                _formatTimestamp(_orderData!['createdAt']),
                isTablet,
              ),
              _buildInfoRow(
                'Status',
                _orderData!['status'] ?? 'N/A',
                isTablet,
                valueColor: _getStatusColor(_orderData!['status'] ?? 'pending'),
              ),
              _buildInfoRow(
                'Payment Method',
                _orderData!['paymentMethod'] ?? 'N/A',
                isTablet,
              ),
              _buildInfoRow(
                'Subtotal',
                'Rs ${(_orderData!['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                isTablet,
                valueColor: Colors.green.shade400,
              ),
              _buildInfoRow(
                'Delivery Charges',
                'Rs ${(_orderData!['deliveryCharge'] ?? 0.0).toStringAsFixed(2)}',
                isTablet,
                valueColor: Colors.green.shade400,
              ),
              _buildInfoRow(
                'Final Total',
                'Rs ${(_orderData!['finalTotal'] ?? 0.0).toStringAsFixed(2)}',
                isTablet,
                valueColor: Colors.green.shade400,
              ),
              _buildPaymentDetails(_orderData!),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Shipping Address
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
              Text(
                'Shipping Address',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _buildInfoRow('Name', _orderData!['userName'] ?? 'N/A', isTablet),
              _buildInfoRow(
                'Phone',
                _orderData!['userPhone'] ?? 'N/A',
                isTablet,
              ),
              _buildInfoRow(
                'Address',
                _orderData!['userAddress'] ?? 'N/A',
                isTablet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Order Items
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
              Text(
                'Order Items (${items.length})',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ...items
                  .map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                width: isTablet ? 60 : 50,
                                height: isTablet ? 90 : 75,
                                color: Colors.white.withOpacity(0.1),
                                child: const Icon(
                                  Icons.book,
                                  color: Colors.white54,
                                  size: 30,
                                ),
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
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Qty: ${item['quantity'] ?? 0}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Rs ${((item['price'] ?? 0) * (item['quantity'] ?? 0)).toStringAsFixed(2)}',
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
                    ),
                  )
                  .toList(),
            ],
          ),
        ),

        // Refresh Button
        const SizedBox(height: 24),
        Center(
          child: ElevatedButton(
            onPressed: _isLoading ? null : _trackOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 24 : 20,
                vertical: isTablet ? 12 : 10,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.refresh,
                  color: Colors.white,
                  size: isTablet ? 18 : 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'Refresh Status',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: isTablet ? 14 : 12,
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

  Widget _buildInfoRow(
    String label,
    String value,
    bool isTablet, {
    Color? valueColor,
  }) {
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.blue)),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(isTablet ? 90 : 80),
            child: ClipPath(
              clipper: _CurvedBottomClipper(),
              child: AppBar(
                backgroundColor: const Color(0xFF0F0F0F), // 🔹 Black app bar
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  'Track Order',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: isTablet ? 24 : 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                centerTitle: true,
              ),
            ),
          ),
          body: Container(
              height: MediaQuery.of(context).size.height,
            decoration: const BoxDecoration(
              color: Color(0xFF0F0F0F), // 🔹 Full black background
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isTablet ? 24 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height:
                        (isTablet ? 90 : 80) +
                        MediaQuery.of(context).padding.top +
                        20,
                  ),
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
                        Text(
                          'Enter Order ID',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 20 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _orderIdController,
                          decoration: InputDecoration(
                            hintText: 'Enter your order ID',
                            hintStyle: GoogleFonts.poppins(
                              color: Colors.white54,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          style: GoogleFonts.poppins(color: Colors.white),
                          onSubmitted: (_) => _trackOrder(),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _trackOrder,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 24 : 20,
                                vertical: isTablet ? 12 : 10,
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Track Order',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: isTablet ? 14 : 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: GoogleFonts.poppins(
                              color: Colors.red,
                              fontSize: isTablet ? 14 : 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_orderData != null) ...[
                    const SizedBox(height: 24),
                    _buildTrackingSteps(),
                    const SizedBox(height: 24),
                    _buildOrderDetails(),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _orderIdController.dispose();
    super.dispose();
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
