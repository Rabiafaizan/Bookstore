import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/BookDetailsPage.dart';
import 'package:bookapp/UserArea/CartPage.dart';
import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/custom_bottom_navigation.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({Key? key}) : super(key: key);

  @override
  _WishlistPageState createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  Future<void> _removeFromWishlist(String bookId, String title) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Wishlist')
          .doc(bookId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title removed from wishlist'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error removing from wishlist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error removing item: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _clearWishlist() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      final wishlistCollection = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Wishlist')
          .get();

      for (var doc in wishlistCollection.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wishlist cleared successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error clearing wishlist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing wishlist: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _addToCart(Map<String, dynamic> wishlistItem) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to add items to cart'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final bookId = wishlistItem['bookId'] ?? '';
    if (bookId.isEmpty) return;

    try {
      // Get current stock from Books collection to ensure accuracy
      final bookDoc = await FirebaseFirestore.instance
          .collection('Books')
          .doc(bookId)
          .get();

      if (!bookDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Book not found'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final bookData = bookDoc.data() as Map<String, dynamic>;
      final currentStock = bookData['stockQuantity'] ?? 0;

      if (currentStock <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Book is out of stock'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Check if item already exists in cart
      final cartDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Cart')
          .doc(bookId)
          .get();

      int newQuantity = 1;
      if (cartDoc.exists) {
        final existingQuantity = (cartDoc.data()?['quantity'] ?? 0) as int;
        newQuantity = existingQuantity + 1;
        if (newQuantity > currentStock) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Cannot add more. Cart already has $existingQuantity items. Stock limit: $currentStock',
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }

      // Add/update item in cart
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Cart')
          .doc(bookId)
          .set({
            'bookId': bookId,
            'title': wishlistItem['title'] ?? 'Unknown Title',
            'author': wishlistItem['author'] ?? 'Unknown Author',
            'price': wishlistItem['price'] ?? 0.0,
            'coverImage': wishlistItem['coverImage'] ?? '',
            'stockQuantity': currentStock,
            'genre': wishlistItem['genre'] ?? '',
            'quantity': newQuantity,
            'addedAt': FieldValue.serverTimestamp(),
            'userId': user.uid,
          }, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cartDoc.exists
                ? 'Updated cart! Total quantity: $newQuantity'
                : 'Added to cart successfully!',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Error adding to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add to cart: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  int _currentBottomIndex = 1;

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
          appBar: AppBar(
            backgroundColor: const Color(0xFF0F0F0F),

            elevation: 0,
          automaticallyImplyLeading: false,

            title: Text(
              'My Wishlist',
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
                    .doc(user.uid)
                    .collection('Wishlist')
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
                                  'Clear Wishlist',
                                  style: GoogleFonts.inter(color: Colors.white),
                                ),
                                content: Text(
                                  'Are you sure you want to remove all items from your wishlist?',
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
                                      _clearWishlist();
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
                          tooltip: 'Clear Wishlist',
                        )
                      : const SizedBox.shrink();
                },
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('Users')
                .doc(user.uid)
                .collection('Wishlist')
                .orderBy('addedAt', descending: true)
                .snapshots(),
            builder: (context, wishlistSnapshot) {
              if (wishlistSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.blue),
                );
              }

              if (wishlistSnapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 60,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading wishlist',
                        style: GoogleFonts.inter(
                          color: Colors.red,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        wishlistSnapshot.error.toString(),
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

              final wishlistItems = wishlistSnapshot.data?.docs ?? [];

              if (wishlistItems.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        color: Colors.white38,
                        size: 80,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Your wishlist is empty',
                        style: GoogleFonts.inter(
                          color: Colors.white70,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Add some books to your wishlist!',
                        style: GoogleFonts.poppins(
                          color: Colors.white60,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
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

              return ListView.builder(
                padding: EdgeInsets.all(isTablet ? 24 : 16),
                itemCount: wishlistItems.length,
                itemBuilder: (context, index) {
                  final wishlistItem =
                      wishlistItems[index].data() as Map<String, dynamic>;
                  final bookId = wishlistItems[index].id;

                  final title = wishlistItem['title'] ?? 'Unknown Title';
                  final author = wishlistItem['author'] ?? 'Unknown Author';
                  final price = (wishlistItem['price'] ?? 0.0).toDouble();
                  final coverImage = wishlistItem['coverImage'] ?? '';
                  final genre = wishlistItem['genre'] ?? '';

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BookDetailsPage(book: wishlistItem),
                        ),
                      );
                    },
                    child: Container(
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
                          // Book Cover
                          Container(
                            width: isTablet ? 80 : 60,
                            height: isTablet ? 120 : 90,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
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
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey[800],
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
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

                          // Book Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline,
                                      color: Colors.blue,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        author,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white70,
                                          fontSize: isTablet ? 14 : 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (genre.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      genre,
                                      style: GoogleFonts.poppins(
                                        color: Colors.blue,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                      ),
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
                              ],
                            ),
                          ),

                          // Action Buttons
                          Column(
                            children: [
                              // Add to Cart Button
                              GestureDetector(
                                onTap: () => _addToCart(wishlistItem),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.blue.withOpacity(0.3),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.shopping_cart_outlined,
                                    color: Colors.blue,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Remove from Wishlist Button
                              GestureDetector(
                                onTap: () => _removeFromWishlist(bookId, title),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.red.withOpacity(0.3),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.favorite,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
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
                  // Already on wishlist
                  break;

                case 2: // Cart
                  Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartPage()),
        );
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
          ),
        );
      },
    );
  }
}
