import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/OrderTrackingPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OrderHistoryPage extends StatelessWidget {
  const OrderHistoryPage({Key? key}) : super(key: key);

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
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildPaymentDetails(Map<String, dynamic> order) {
    final paymentDetails = order['paymentDetails'] as Map<String, dynamic>?;
    if (paymentDetails == null || paymentDetails.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          'Payment Details:',
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        ...paymentDetails.entries.map((entry) {
          String displayKey = entry.key;
          // Make keys more readable
          if (entry.key == 'bankName') displayKey = 'Bank Name';
          if (entry.key == 'accountHolder') displayKey = 'Account Holder';
          if (entry.key == 'transactionId') displayKey = 'Transaction ID';
          if (entry.key == 'accountNumber') displayKey = 'Account Number';
          if (entry.key == 'accountTitle') displayKey = 'Account Title';

          return Text(
            '$displayKey: ${entry.value}',
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
          );
        }).toList(),
      ],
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
          backgroundColor: const Color(0xFF0F0F0F),
          extendBodyBehindAppBar: true,
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(isTablet ? 90 : 80),
            child: ClipPath(
              clipper: _CurvedBottomClipper(),
              child: AppBar(
                backgroundColor: const Color(0xFF0F0F0F),
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Back',
                ),
                title: Text(
                  'Order History',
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
            decoration: const BoxDecoration(color: const Color(0xFF0F0F0F)),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Orders')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Padding(
                    padding: EdgeInsets.only(
                      top:
                          AppBar().preferredSize.height +
                          MediaQuery.of(context).padding.top +
                          20,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.blue),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  print('Query Error: ${snapshot.error}');
                  return Padding(
                    padding: EdgeInsets.all(isTablet ? 24 : 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height:
                              AppBar().preferredSize.height +
                              MediaQuery.of(context).padding.top +
                              20,
                        ),
                        Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: isTablet ? 80 : 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading orders',
                          style: GoogleFonts.inter(
                            color: Colors.red,
                            fontSize: isTablet ? 20 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Please try again or check your connection',
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: isTablet ? 16 : 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () =>
                              (context as Element).markNeedsBuild(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Retry',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: isTablet ? 16 : 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final orders = snapshot.data?.docs ?? [];

                orders.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aTimestamp = aData['createdAt'] as Timestamp?;
                  final bTimestamp = bData['createdAt'] as Timestamp?;

                  if (aTimestamp == null && bTimestamp == null) return 0;
                  if (aTimestamp == null) return 1;
                  if (bTimestamp == null) return -1;

                  return bTimestamp.compareTo(aTimestamp);
                });

                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(isTablet ? 24 : 16),
                      child: Column(
                        mainAxisSize: MainAxisSize
                            .min, // Column ko jitna zarurat hai utna space
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history,
                            color: Colors.white38,
                            size: isTablet ? 100 : 80,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No Orders Found',
                            style: GoogleFonts.inter(
                              color: Colors.white70,
                              fontSize: isTablet ? 24 : 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Place an order to see it here!',
                            style: GoogleFonts.poppins(
                              color: Colors.white60,
                              fontSize: isTablet ? 16 : 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 32 : 24,
                                vertical: isTablet ? 16 : 12,
                              ),
                            ),
                            child: Text(
                              'Browse Books',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: isTablet ? 16 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.only(
                    left: isTablet ? 24 : 16,
                    right: isTablet ? 24 : 16,
                    bottom: isTablet ? 24 : 16,
                    top:
                        (isTablet ? 90 : 80) +
                        MediaQuery.of(context).padding.top +
                        20,
                  ),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index].data() as Map<String, dynamic>;
                    final orderId = order['orderId'] ?? orders[index].id;
                    final items = order['items'] as List<dynamic>;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.symmetric(
                          horizontal: isTablet ? 24 : 16,
                          vertical: isTablet ? 16 : 12,
                        ),
                        leading: CircleAvatar(
                          radius: isTablet ? 24 : 20,
                          backgroundColor: _getStatusColor(
                            order['status'] ?? 'pending',
                          ),
                          child: Icon(
                            (order['status'] ?? 'pending').toLowerCase() ==
                                    'pending'
                                ? Icons.hourglass_empty
                                : (order['status'] ?? 'pending')
                                      .toLowerCase()
                                      .contains('payment')
                                ? Icons.payment
                                : (order['status'] ?? 'pending')
                                          .toLowerCase() ==
                                      'confirmed'
                                ? Icons.assignment_turned_in
                                : (order['status'] ?? 'pending')
                                          .toLowerCase() ==
                                      'shipped'
                                ? Icons.local_shipping
                                : (order['status'] ?? 'pending')
                                          .toLowerCase() ==
                                      'delivered'
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: Colors.white,
                            size: isTablet ? 20 : 16,
                          ),
                        ),
                        title: Text(
                          'Order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 18 : 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              'Date: ${_formatTimestamp(order['createdAt'])}',
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: isTablet ? 14 : 12,
                              ),
                            ),
                            Text(
                              'Final Total: Rs ${(order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                              style: GoogleFonts.inter(
                                color: Colors.green.shade400,
                                fontSize: isTablet ? 14 : 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: EdgeInsets.all(isTablet ? 16 : 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Status: ${order['status'] ?? 'Pending'}',
                                      style: GoogleFonts.poppins(
                                        color: _getStatusColor(
                                          order['status'] ?? 'pending',
                                        ),
                                        fontSize: isTablet ? 14 : 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Items: ${order['totalItems'] ?? 0}',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white70,
                                        fontSize: isTablet ? 14 : 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Order Summary
                                Text(
                                  'Order Summary:',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: isTablet ? 16 : 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Subtotal: Rs ${(order['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                if (order['deliveryCharge'] != null)
                                  Text(
                                    'Delivery Charges: Rs ${(order['deliveryCharge'] ?? 0.0).toStringAsFixed(2)}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: isTablet ? 14 : 12,
                                    ),
                                  ),
                                Text(
                                  'Final Total: Rs ${(order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                                  style: GoogleFonts.inter(
                                    color: Colors.green.shade400,
                                    fontSize: isTablet ? 14 : 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                const SizedBox(height: 12),
                                Text(
                                  'Shipping Information:',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: isTablet ? 16 : 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Name: ${order['userName'] ?? 'N/A'}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                Text(
                                  'Phone: ${order['userPhone'] ?? 'N/A'}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                Text(
                                  'Address: ${order['userAddress'] ?? 'N/A'}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Payment: ${order['paymentMethod'] ?? 'COD'}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                // Payment details
                                _buildPaymentDetails(order),

                                const SizedBox(height: 12),
                                Text(
                                  'Items:',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: isTablet ? 16 : 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...items
                                    .map(
                                      (item) => Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: CachedNetworkImage(
                                                imageUrl:
                                                    item['coverImage'] ?? '',
                                                width: isTablet ? 60 : 50,
                                                height: isTablet ? 90 : 75,
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) =>
                                                    Container(
                                                      width: isTablet ? 60 : 50,
                                                      height: isTablet
                                                          ? 90
                                                          : 75,
                                                      color: Colors.white
                                                          .withOpacity(0.1),
                                                      child: const Center(
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color:
                                                                  Colors.blue,
                                                            ),
                                                      ),
                                                    ),
                                                errorWidget:
                                                    (
                                                      context,
                                                      url,
                                                      error,
                                                    ) => Container(
                                                      width: isTablet ? 60 : 50,
                                                      height: isTablet
                                                          ? 90
                                                          : 75,
                                                      color: Colors.white
                                                          .withOpacity(0.1),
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
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item['title'] ?? 'Unknown',
                                                    style: GoogleFonts.inter(
                                                      color: Colors.white,
                                                      fontSize: isTablet
                                                          ? 14
                                                          : 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    item['author'] ?? 'Unknown',
                                                    style: GoogleFonts.poppins(
                                                      color: Colors.white70,
                                                      fontSize: isTablet
                                                          ? 12
                                                          : 10,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Qty: ${item['quantity'] ?? 0}',
                                                    style: GoogleFonts.poppins(
                                                      color: Colors.white70,
                                                      fontSize: isTablet
                                                          ? 12
                                                          : 10,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Rs ${((item['price'] ?? 0) * (item['quantity'] ?? 0)).toStringAsFixed(2)}',
                                                    style: GoogleFonts.inter(
                                                      color:
                                                          Colors.green.shade400,
                                                      fontSize: isTablet
                                                          ? 12
                                                          : 10,
                                                      fontWeight:
                                                          FontWeight.w600,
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
                          const SizedBox(height: 16),
                          Center(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        OrderTrackingPage(orderId: orderId),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF141413),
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
                                    Icons.track_changes,
                                    color: Colors.white,
                                    size: isTablet ? 18 : 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Track Order',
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
                          const SizedBox(height: 16),
                        ],
                      ),
                    );
                  },
                );
              },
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
