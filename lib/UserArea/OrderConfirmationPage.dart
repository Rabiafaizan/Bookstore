import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/OrderHistoryPage.dart';
import 'package:bookapp/UserArea/OrderTrackingPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OrderConfirmationPage extends StatelessWidget {
  final Map<String, dynamic> orderData;

  const OrderConfirmationPage({Key? key, required this.orderData}) : super(key: key);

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

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    final date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final items = orderData['items'] as List<dynamic>? ?? [];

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
                backgroundColor: const Color(0xFF212121),
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
                  onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                ),
                title: Text(
                  'Order Confirmation',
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
            decoration: const BoxDecoration(
              color: Color(0xFF0F0F0F),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isTablet ? 24 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: (isTablet ? 90 : 80) + MediaQuery.of(context).padding.top + 20),
                  // Success Message
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your order has been placed successfully!',
                                style: GoogleFonts.inter(
                                  color: Colors.green.shade400,
                                  fontSize: isTablet ? 18 : 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (orderData['status'] == 'Payment Verification Pending') ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Your payment is under verification. You will be notified once confirmed.',
                                  style: GoogleFonts.poppins(
                                    color: Colors.amber,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Order Details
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
                          'Order Details',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 20 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('Order ID', orderData['orderId'] ?? 'N/A', isTablet),
                        _buildInfoRow('Order Date', _formatTimestamp(orderData['createdAt']), isTablet),
                        _buildInfoRow('Status', orderData['status'] ?? 'Pending', isTablet,
                            valueColor: _getStatusColor(orderData['status'] ?? 'Pending')),
                        _buildInfoRow('Payment Method', orderData['paymentMethod'] ?? 'N/A', isTablet),
                        _buildPaymentDetails(context, orderData),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Shipping Information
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
                          'Shipping Information',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 20 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('Name', orderData['userName'] ?? 'N/A', isTablet),
                        _buildInfoRow('Phone', orderData['userPhone'] ?? 'N/A', isTablet),
                        _buildInfoRow('Address', orderData['userAddress'] ?? 'N/A', isTablet),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Order Items
                  Text(
                    'Order Items (${items.length})',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: isTablet ? 20 : 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Container(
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
                                    'PKR ${((item['price'] ?? 0.0) * (item['quantity'] ?? 0)).toStringAsFixed(2)}',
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
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  // Order Summary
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
                          'Order Summary',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 20 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Items',
                              style: GoogleFonts.inter(color: Colors.white, fontSize: isTablet ? 16 : 14),
                            ),
                            Text(
                              '${orderData['totalItems'] ?? 0}',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 16 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Subtotal',
                              style: GoogleFonts.inter(color: Colors.white, fontSize: isTablet ? 16 : 14),
                            ),
                            Text(
                              'PKR ${(orderData['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 16 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Delivery Charges',
                              style: GoogleFonts.inter(color: Colors.white, fontSize: isTablet ? 16 : 14),
                            ),
                            Text(
                              'PKR ${(orderData['deliveryCharge'] ?? 0.0).toStringAsFixed(2)}',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 16 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white24, height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Final Total',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 18 : 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'PKR ${(orderData['finalTotal'] ?? orderData['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                              style: GoogleFonts.inter(
                                color: Colors.green.shade400,
                                fontSize: isTablet ? 18 : 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Buttons
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 14),
                              ),
                              child: Text(
                                'Continue Shopping',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: isTablet ? 16 : 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const OrderHistoryPage()),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 14),
                              ),
                              child: Text(
                                'Order History',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: isTablet ? 16 : 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderTrackingPage(orderId: orderData['orderId']),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(255, 49, 49, 49),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 14),
                          ),
                          child: Text(
                            'Track This Order',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: isTablet ? 16 : 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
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