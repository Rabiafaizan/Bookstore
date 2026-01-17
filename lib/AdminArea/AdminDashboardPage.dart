
import 'package:bookapp/AdminArea/DrawerPage.dart';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({Key? key}) : super(key: key);

  @override
  _AdminDashboardPageState createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic> _dashboardData = {
    'totalOrders': 0,
    'totalRevenue': 0.0,
    'pendingOrders': 0,
    'deliveredOrders': 0,
  };

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final ordersSnapshot = await FirebaseFirestore.instance
          .collection('Orders')
          .get();

      int totalOrders = ordersSnapshot.docs.length;
      double totalRevenue = 0.0;
      int pendingOrders = 0;
      int deliveredOrders = 0;

      for (var doc in ordersSnapshot.docs) {
        final order = doc.data();
        totalRevenue += (order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toDouble();
        if (order['status'] == 'Pending') {
          pendingOrders++;
        } else if (order['status'] == 'Delivered') {
          deliveredOrders++;
        }
      }

      setState(() {
        _dashboardData = {
          'totalOrders': totalOrders,
          'totalRevenue': totalRevenue,
          'pendingOrders': pendingOrders,
          'deliveredOrders': deliveredOrders,
        };
      });
    } catch (e) {
      setState(() {
        _error = 'Error fetching dashboard data: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, bool isTablet) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: isTablet ? 28 : 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: isTablet ? 14 : 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrders() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Orders')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.blue));
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Error loading recent orders',
              style: GoogleFonts.poppins(color: Colors.red, fontSize: 14),
            ),
          );
        }

        final orders = snapshot.data?.docs ?? [];

        if (orders.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No recent orders',
              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: orders.map((doc) {
            final order = doc.data() as Map<String, dynamic>;
            order['orderId'] = doc.id;
            final isTablet = MediaQuery.of(context).size.width > 600;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order #${order['orderId']}',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 16 : 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          order['userName'] ?? 'N/A',
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: isTablet ? 14 : 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Rs ${(order['finalTotal'] ?? order['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                      color: Colors.green.shade400,
                      fontSize: isTablet ? 16 : 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final user = FirebaseAuth.instance.currentUser;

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
            automaticallyImplyLeading: false,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            title: Text(
              'Admin Dashboard',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                onPressed: _fetchDashboardData,
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Refresh Data',
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(color: Color(0xFF0F0F0F)),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isTablet ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: (isTablet ? 90 : 80) + MediaQuery.of(context).padding.top + 20),
              if (_isLoading)
                const Center(child: CircularProgressIndicator(color: Colors.blue)),
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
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
              Text(
                'Overview',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isTablet ? 24 : 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: isTablet ? 2 : 1,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: isTablet ? 2 : 3,
                children: [
                  _buildMetricCard(
                    'Total Orders',
                    _dashboardData['totalOrders'].toString(),
                    Icons.shopping_cart,
                    Colors.blue,
                    isTablet,
                  ),
                  _buildMetricCard(
                    'Total Revenue',
                    'Rs ${_dashboardData['totalRevenue'].toStringAsFixed(2)}',
                    Icons.attach_money,
                    Colors.green,
                    isTablet,
                  ),
                  _buildMetricCard(
                    'Pending Orders',
                    _dashboardData['pendingOrders'].toString(),
                    Icons.hourglass_empty,
                    Colors.orange,
                    isTablet,
                  ),
                  _buildMetricCard(
                    'Delivered Orders',
                    _dashboardData['deliveredOrders'].toString(),
                    Icons.check_circle,
                    Colors.purple,
                    isTablet,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Recent Orders',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isTablet ? 24 : 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _buildRecentOrders(),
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



