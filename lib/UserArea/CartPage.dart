import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/CheckoutPage.dart'; // Add this import
import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/WishlistPage.dart';
import 'package:bookapp/UserArea/custom_bottom_navigation.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CartPage extends StatefulWidget {
  const CartPage({Key? key}) : super(key: key);

  @override
  _CartPageState createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  Future<Map<String, dynamic>> _calculateTotals(
    List<QueryDocumentSnapshot> cartItems,
  ) async {
    double totalPrice = 0;
    int totalItems = 0;

    for (var doc in cartItems) {
      final cartItem = doc.data() as Map<String, dynamic>;
      final quantity = (cartItem['quantity'] ?? 1) as num;

      // Get price from cart item first (more reliable), then from Books collection as fallback
      double price = 0.0;
      if (cartItem['price'] != null) {
        price = (cartItem['price']).toDouble();
      } else {
        // Fallback: fetch from Books collection
        try {
          final bookSnapshot = await FirebaseFirestore.instance
              .collection('Books')
              .doc(doc.id)
              .get();
          if (bookSnapshot.exists) {
            final book = bookSnapshot.data() as Map<String, dynamic>;
            price = (book['price'] ?? 0.0).toDouble();
          }
        } catch (e) {
          print('Error fetching book price for ${doc.id}: $e');
        }
      }

      totalPrice += price * quantity;
      totalItems += quantity.toInt();
    }
    return {'totalPrice': totalPrice, 'totalItems': totalItems};
  }

  Future<void> _updateQuantity(String bookId, int newQuantity) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      if (newQuantity <= 0) {
        // Remove item from cart
        await FirebaseFirestore.instance
            .collection('Users')
            .doc(user.uid) // Use UID instead of email
            .collection('Cart')
            .doc(bookId)
            .delete();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item removed from cart'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        // Get current cart item to check stock
        final cartDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(user.uid)
            .collection('Cart')
            .doc(bookId)
            .get();

        if (cartDoc.exists) {
          final cartData = cartDoc.data() as Map<String, dynamic>;
          final stockQuantity = cartData['stockQuantity'] ?? 0;

          if (newQuantity > stockQuantity) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Cannot add more than $stockQuantity items (stock limit)',
                ),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }

          // Update quantity
          await FirebaseFirestore.instance
              .collection('Users')
              .doc(user.uid) // Use UID instead of email
              .collection('Cart')
              .doc(bookId)
              .update({
                'quantity': newQuantity,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        }
      }
    } catch (e) {
      print('Error updating quantity: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating cart: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _clearCart() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      final cartCollection = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Cart')
          .get();

      for (var doc in cartCollection.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cart cleared successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error clearing cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing cart: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _proceedToCheckout(
    List<QueryDocumentSnapshot> cartItems,
    double totalAmount,
    int totalItems,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Prepare cart items data for checkout
    List<Map<String, dynamic>> checkoutItems = cartItems.map((doc) {
      final cartItem = doc.data() as Map<String, dynamic>;
      return {
        'bookId': doc.id,
        'title': cartItem['title'] ?? 'Unknown Title',
        'author': cartItem['author'] ?? 'Unknown Author',
        'price': (cartItem['price'] ?? 0.0).toDouble(),
        'quantity': cartItem['quantity'] ?? 1,
        'coverImage': cartItem['coverImage'] ?? '',
        'stockQuantity': cartItem['stockQuantity'] ?? 0,
      };
    }).toList();

    // Navigate to checkout page
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CheckoutPage(
          cartItems: checkoutItems,
          totalAmount: totalAmount,
          totalItems: totalItems,
        ),
      ),
    );
  }
    int _currentBottomIndex = 2;


  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        return Scaffold(
            backgroundColor: const Color(0xFF0F0F0F),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: const Color(0xFF0F0F0F),
            elevation: 0,
             automaticallyImplyLeading: false,
            // leading: IconButton(
            //   icon: const Icon(
            //     Icons.arrow_back_ios,
            //     color: Colors.white,
            //     size: 20,
            //   ),
            //   onPressed: () => Navigator.pop(context),
            //   tooltip: 'Back',
            // ),
            title: Text(
              'My Cart',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            centerTitle: true,
            actions: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Users')
                    .doc(user.uid) // Use UID instead of email
                    .collection('Cart')
                    .snapshots(),
                builder: (context, snapshot) {
                  final hasItems =
                      snapshot.hasData && snapshot.data!.docs.isNotEmpty;
                  return hasItems
                      ? IconButton(
                          icon: const Icon(
                            Icons.delete_sweep,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: const Color(0xFF1A1A1A),
                                title: Text(
                                  'Clear Cart',
                                  style: GoogleFonts.inter(color: Colors.white),
                                ),
                                content: Text(
                                  'Are you sure you want to remove all items from your cart?',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      'Cancel',
                                      style: GoogleFonts.poppins(
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _clearCart();
                                    },
                                    child: Text(
                                      'Clear',
                                      style: GoogleFonts.poppins(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          tooltip: 'Clear Cart',
                        )
                      : const SizedBox.shrink();
                },
              ),
            ],
          ),
          body: Container(
            decoration: const BoxDecoration(color: Color(0xFF0F0F0F)),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Users')
                  .doc(user.uid) // Use UID instead of email
                  .collection('Cart')
                  .snapshots(),
              builder: (context, cartSnapshot) {
                if (cartSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.blue),
                  );
                }
                if (cartSnapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red, size: 60),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading cart',
                          style: GoogleFonts.inter(
                            color: Colors.red,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cartSnapshot.error.toString(),
                          style: GoogleFonts.poppins(
                            color: Colors.white60,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {}); // Trigger rebuild
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                          ),
                          child: Text(
                            'Retry',
                            style: GoogleFonts.poppins(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final cartItems = cartSnapshot.data?.docs ?? [];
                if (cartItems.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          color: Colors.white38,
                          size: 80,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Your cart is empty',
                          style: GoogleFonts.inter(
                            color: Colors.white70,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add some books to get started!',
                          style: GoogleFonts.poppins(
                            color: Colors.white60,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_)=> Home())),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            'Browse Books',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return FutureBuilder<Map<String, dynamic>>(
                  future: _calculateTotals(cartItems),
                  builder: (context, totalSnapshot) {
                    if (totalSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.blue),
                      );
                    }
                    final totalPrice =
                        totalSnapshot.data?['totalPrice']?.toDouble() ?? 0.0;
                    final totalItems =
                        totalSnapshot.data?['totalItems']?.toInt() ?? 0;

                    return Column(
                      children: [
                        SizedBox(
                          height:
                              AppBar().preferredSize.height +
                              MediaQuery.of(context).padding.top,
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: EdgeInsets.all(isTablet ? 24 : 16),
                            itemCount: cartItems.length,
                            itemBuilder: (context, index) {
                              final cartItem =
                                  cartItems[index].data()
                                      as Map<String, dynamic>;
                              final bookId = cartItems[index].id;
                              final quantity = (cartItem['quantity'] ?? 1)
                                  .toInt();

                              // Get data from cart item (more reliable than fetching from Books collection)
                              final title =
                                  cartItem['title'] ?? 'Unknown Title';
                              final author =
                                  cartItem['author'] ?? 'Unknown Author';
                              final price = (cartItem['price'] ?? 0.0)
                                  .toDouble();
                              final coverImage = cartItem['coverImage'] ?? '';
                              final stockQuantity =
                                  (cartItem['stockQuantity'] ?? 0).toInt();
                              final itemTotal = price * quantity;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.1),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: isTablet ? 80 : 60,
                                      height: isTablet ? 120 : 90,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.3,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: coverImage.isNotEmpty
                                            ? CachedNetworkImage(
                                                imageUrl: coverImage,
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) =>
                                                    Container(
                                                      color: Colors.grey[800],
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
                                                      color: Colors.grey[800],
                                                      child: const Center(
                                                        child: Icon(
                                                          Icons.book,
                                                          color: Colors.white54,
                                                          size: 30,
                                                        ),
                                                      ),
                                                    ),
                                              )
                                            : Container(
                                                color: Colors.grey[800],
                                                child: const Center(
                                                  child: Icon(
                                                    Icons.book,
                                                    color: Colors.white54,
                                                    size: 30,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: GoogleFonts.inter(
                                              color: Colors.white,
                                              fontSize: isTablet ? 18 : 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            author,
                                            style: GoogleFonts.poppins(
                                              color: Colors.white70,
                                              fontSize: isTablet ? 14 : 12,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'PKR ${price.toStringAsFixed(2)}',
                                            style: GoogleFonts.inter(
                                              color: Colors.green.shade400,
                                              fontSize: isTablet ? 16 : 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (stockQuantity == 0)
                                            Text(
                                              'Out of Stock',
                                              style: GoogleFonts.poppins(
                                                color: Colors.red.shade400,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Row(
                                          children: [
                                            GestureDetector(
                                              onTap: () => _updateQuantity(
                                                bookId,
                                                quantity - 1,
                                              ),
                                              child: Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: Colors.blue
                                                      .withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Icon(
                                                  Icons.remove,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 40,
                                              alignment: Alignment.center,
                                              child: Text(
                                                quantity.toString(),
                                                style: GoogleFonts.inter(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: quantity >= stockQuantity
                                                  ? null
                                                  : () => _updateQuantity(
                                                      bookId,
                                                      quantity + 1,
                                                    ),
                                              child: Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color:
                                                      quantity >= stockQuantity
                                                      ? Colors.grey.withOpacity(
                                                          0.2,
                                                        )
                                                      : Colors.blue.withOpacity(
                                                          0.2,
                                                        ),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Icon(
                                                  Icons.add,
                                                  color:
                                                      quantity >= stockQuantity
                                                      ? Colors.white38
                                                      : Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Total: PKR ${itemTotal.toStringAsFixed(2)}',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.all(isTablet ? 24 : 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withOpacity(0.1),
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Items',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: isTablet ? 18 : 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '$totalItems',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: isTablet ? 18 : 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Price',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: isTablet ? 20 : 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'PKR ${totalPrice.toStringAsFixed(2)}',
                                    style: GoogleFonts.inter(
                                      color: Colors.green.shade400,
                                      fontSize: isTablet ? 20 : 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: isTablet ? 56 : 48,
                                child: ElevatedButton(
                                  onPressed: totalItems > 0
                                      ? () => _proceedToCheckout(
                                          cartItems,
                                          totalPrice,
                                          totalItems,
                                        )
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'Proceed to Checkout',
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
                        ),
                      ],
                    );
                  },
                );
              },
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
                ///already
                  break;

                case 3: // Profile
                Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const UserProfilePage()),
        );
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
      },
    );
  }
}
