import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/CartPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class BookDetailsPage extends StatefulWidget {
  final Map<String, dynamic> book;
  const BookDetailsPage({Key? key, required this.book}) : super(key: key);
  @override
  _BookDetailsPageState createState() => _BookDetailsPageState();
}

class _BookDetailsPageState extends State<BookDetailsPage> {
  late Map<String, dynamic> _book;
  int quantity = 1;
  bool isInWishlist = false;
  List<Map<String, dynamic>> recommendedBooks = [];
  bool loadingRecommendations = true;
  final TextEditingController _reviewController = TextEditingController();
  int _selectedRating = 0;

  @override
  void initState() {
    super.initState();
    _book = Map.from(widget.book);
    print('Book ID: ${_book['bookId']}');
    print('All book data: $_book');
    _checkWishlistStatus();
    _fetchRecommendedBooks();
  }

  Future<void> _checkWishlistStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final bookId = _book['bookId'] ?? _book['id'] ?? _book.keys.first ?? '';
    if (bookId.isEmpty) return;

    try {
      final wishlistDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Wishlist')
          .doc(bookId)
          .get();

      setState(() {
        isInWishlist = wishlistDoc.exists;
      });
    } catch (e) {
      print('Error checking wishlist status: $e');
    }
  }

  Future<void> _fetchRecommendedBooks() async {
    try {
      final genre = _book['genre'];
      if (genre == null) return;

      final currentBookId =
          _book['bookId'] ?? _book['id'] ?? _book.keys.first ?? '';

      final snapshot = await FirebaseFirestore.instance
          .collection('Books')
          .where('genre', isEqualTo: genre)
          .limit(10)
          .get();

      List<Map<String, dynamic>> books = [];
      for (var doc in snapshot.docs) {
        if (doc.id != currentBookId) {
          // Exclude current book
          Map<String, dynamic> bookData = doc.data();
          bookData['bookId'] = doc.id;
          books.add(bookData);
        }
      }

      setState(() {
        recommendedBooks = books;
        loadingRecommendations = false;
      });
    } catch (e) {
      print('Error fetching recommended books: $e');
      setState(() {
        loadingRecommendations = false;
      });
    }
  }

  Future<void> _toggleWishlist() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to add items to wishlist'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final bookId = _book['bookId'] ?? _book['id'] ?? _book.keys.first ?? '';
    if (bookId.isEmpty) return;

    try {
      final wishlistRef = FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Wishlist')
          .doc(bookId);

      if (isInWishlist) {
        await wishlistRef.delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from wishlist'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        await wishlistRef.set({
          'bookId': bookId,
          'title': _book['title'] ?? 'Unknown Title',
          'author': _book['author'] ?? 'Unknown Author',
          'price': _book['price'] ?? 0.0,
          'coverImage': _book['coverImage'] ?? '',
          'genre': _book['genre'] ?? '',
          'addedAt': FieldValue.serverTimestamp(),
          'userId': user.uid,
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to wishlist'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      setState(() {
        isInWishlist = !isInWishlist;
      });
    } catch (e) {
      print('Error toggling wishlist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // 🔹 Submit or Update Review
  Future<void> _submitReview() async {
    final Users = FirebaseAuth.instance.currentUser;
    if (Users == null) return;

    if (_reviewController.text.trim().isEmpty || _selectedRating == 0) return;

    final userDoc = await FirebaseFirestore.instance
        .collection("Users")
        .doc(Users.uid)
        .get();
    final UsersData = userDoc.data() ?? {};

    final reviewRef = FirebaseFirestore.instance
        .collection('Books')
        .doc(widget.book['id'])
        .collection('Reviews')
        .doc(Users.uid); // one review per user

    await reviewRef.set({
      'usersId': Users.uid,
      'name': UsersData['name'] ?? Users.displayName ?? "Anonymous",
      'email': Users.email,
      'profilePicture': UsersData['profilePicture'] ?? "",
      'review': _reviewController.text.trim(),
      'rating': _selectedRating,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    setState(() {
      _reviewController.clear();
      _selectedRating = 0;
    });
  }

  // 🔹 Delete Review with Yes/No confirmation (styled buttons)
  Future<void> _deleteReview(String reviewId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Review"),
        content: const Text("Are you sure you want to delete this review?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("No", style: TextStyle(color: Colors.blue)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Yes",
              style: TextStyle(color: Colors.red), // ✅ Destructive action (Red)
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection("Books")
          .doc(widget.book['id'])
          .collection("Reviews")
          .doc(reviewId)
          .delete();
    }
  }

  // 🔹 Toggle Like
  Future<void> _toggleLike(String reviewId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final likeRef = FirebaseFirestore.instance
        .collection('Books')
        .doc(widget.book['id'])
        .collection('Reviews')
        .doc(reviewId)
        .collection('Likes')
        .doc(user.uid);

    final doc = await likeRef.get();
    if (doc.exists) {
      await likeRef.delete();
    } else {
      await likeRef.set({'likedAt': FieldValue.serverTimestamp()});
    }
  }

  // 🔹 Edit Dialog
  void _showEditDialog(String reviewId, String oldReview, int oldRating) {
    final TextEditingController editController = TextEditingController(
      text: oldReview,
    );
    int updatedRating = oldRating;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                "Edit Review",
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < updatedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            updatedRating = index + 1;
                          });
                        },
                      );
                    }),
                  ),
                  TextField(
                    controller: editController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Update your review...",
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white12,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    if (editController.text.trim().isEmpty ||
                        updatedRating == 0)
                      return;

                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) return;

                    final userDoc = await FirebaseFirestore.instance
                        .collection("Users")
                        .doc(user.uid)
                        .get();
                    final userData = userDoc.data() ?? {};

                    await FirebaseFirestore.instance
                        .collection("Books")
                        .doc(widget.book['id'])
                        .collection("Reviews")
                        .doc(reviewId)
                        .set({
                          'usersId': user.uid,
                          'name':
                              userData['name'] ??
                              user.displayName ??
                              "Anonymous",
                          'email': user.email,
                          'profilePicture': userData['profilePicture'] ?? "",
                          'review': editController.text.trim(),
                          'rating': updatedRating,
                          'createdAt': FieldValue.serverTimestamp(),
                        }, SetOptions(merge: true));

                    Navigator.pop(context);
                  },
                  child: const Text("Update"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔹 Build Stars
  Widget _buildStars(int rating) {
    return Row(
      children: List.generate(5, (index) {
        return Icon(
          index < rating ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: 18,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0F0F), Color(0xFF1A1A1A), Color(0xFF0F0F0F)],
          ),
        ),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Custom App Bar with Book Cover Background
            SliverAppBar(
              expandedHeight: isTablet ? 400 : 320,
              pinned: true,
              stretch: true,
              backgroundColor: Colors.transparent,
              leading: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              actions: [
                Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),

                  child: IconButton(
                    icon: Icon(
                      isInWishlist ? Icons.favorite : Icons.favorite_border,
                      color: isInWishlist ? Colors.red : Colors.white,
                      size: 20,
                    ),
                    onPressed: _toggleWishlist,
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.3),
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                      child: Image.network(
                        _book['coverImage'] ??
                            'https://via.placeholder.com/300',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.grey.shade800,
                                  Colors.grey.shade900,
                                ],
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.menu_book,
                                color: Colors.white38,
                                size: 80,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.8),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Book Content
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(isTablet ? 32.0 : 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Book Title & Author Section
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: isTablet ? 120 : 80,
                            height: isTablet ? 160 : 120,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.5),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                _book['coverImage'] ??
                                    'https://via.placeholder.com/300',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey[700],
                                    child: Center(
                                      child: Icon(
                                        Icons.book,
                                        color: Colors.white54,
                                        size: 30,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          SizedBox(width: isTablet ? 24 : 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _book['title'] ?? 'Unknown Title',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: isTablet ? 28 : 22,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline,
                                      color: Colors.blue,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        _book['author'] ?? 'Unknown Author',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white70,
                                          fontSize: isTablet ? 16 : 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (_book['genre'] != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.blue.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Text(
                                      _book['genre'],
                                      style: GoogleFonts.poppins(
                                        color: Colors.blue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      // Price & Stock Section
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Price',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white60,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                Text(
                                  'PKR ${_book['price']?.toString() ?? '0.00'}',
                                  style: GoogleFonts.inter(
                                    color: Colors.green.shade400,
                                    fontSize: isTablet ? 24 : 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Stock',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white60,
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.inventory_2_outlined,
                                      color: (_book['stockQuantity'] ?? 0) > 0
                                          ? Colors.green.shade400
                                          : Colors.red.shade400,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${_book['stockQuantity']?.toString() ?? '0'} available',
                                      style: GoogleFonts.inter(
                                        color: (_book['stockQuantity'] ?? 0) > 0
                                            ? Colors.green.shade400
                                            : Colors.red.shade400,
                                        fontSize: isTablet ? 16 : 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Description Section
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 20,
                                  color: Colors.blue,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'About this book',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: isTablet ? 20 : 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _book['description'] ??
                                  'No description available for this book.',
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: isTablet ? 16 : 14,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Action Buttons with Quantity Selector
                      Column(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Quantity',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: isTablet ? 16 : 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: quantity > 1
                                            ? () {
                                                setState(() {
                                                  quantity--;
                                                });
                                              }
                                            : null,
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: quantity > 1
                                                ? Colors.blue.withOpacity(0.2)
                                                : Colors.grey.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.remove,
                                            color: quantity > 1
                                                ? Colors.white
                                                : Colors.white38,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 50,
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
                                        onTap:
                                            quantity <
                                                (_book['stockQuantity'] ?? 1)
                                            ? () {
                                                setState(() {
                                                  quantity++;
                                                });
                                              }
                                            : null,
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color:
                                                quantity <
                                                    (_book['stockQuantity'] ??
                                                        1)
                                                ? Colors.blue.withOpacity(0.2)
                                                : Colors.grey.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.add,
                                            color:
                                                quantity <
                                                    (_book['stockQuantity'] ??
                                                        1)
                                                ? Colors.white
                                                : Colors.white38,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: isTablet ? 56 : 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.blue.shade600,
                                        Colors.blue.shade800,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.blue.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: (_book['stockQuantity'] ?? 0) > 0
                                        ? () async {
                                            final user = FirebaseAuth
                                                .instance
                                                .currentUser;
                                            if (user == null) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Please login to add items to cart',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                              return;
                                            }

                                            final bookId =
                                                _book['bookId'] ??
                                                _book['id'] ??
                                                _book.keys.first ??
                                                '';
                                            if (bookId.isEmpty) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Book ID not found',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                              return;
                                            }

                                            final stockQuantity =
                                                _book['stockQuantity'] ?? 0;
                                            if (quantity > stockQuantity) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Cannot add more than $stockQuantity items (stock limit)',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                              return;
                                            }

                                            try {
                                              // Check if item already exists in cart
                                              final cartDoc =
                                                  await FirebaseFirestore
                                                      .instance
                                                      .collection('Users')
                                                      .doc(user.uid)
                                                      .collection('Cart')
                                                      .doc(bookId)
                                                      .get();

                                              int newQuantity = quantity;
                                              if (cartDoc.exists) {
                                                final existingQuantity =
                                                    (cartDoc.data()?['quantity'] ??
                                                            0)
                                                        as int;
                                                newQuantity =
                                                    existingQuantity + quantity;
                                                if (newQuantity >
                                                    stockQuantity) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Cannot add more. Cart already has $existingQuantity items. Stock limit: $stockQuantity',
                                                      ),
                                                      backgroundColor:
                                                          Colors.red,
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                                  return;
                                                }
                                              }

                                              await FirebaseFirestore.instance
                                                  .collection('Users')
                                                  .doc(user.uid)
                                                  .collection('Cart')
                                                  .doc(bookId)
                                                  .set({
                                                    'bookId': bookId,
                                                    'title':
                                                        _book['title'] ??
                                                        'Unknown Title',
                                                    'author':
                                                        _book['author'] ??
                                                        'Unknown Author',
                                                    'price':
                                                        _book['price'] ?? 0.0,
                                                    'coverImage':
                                                        _book['coverImage'] ??
                                                        '',
                                                    'stockQuantity':
                                                        _book['stockQuantity'] ??
                                                        0,
                                                    'genre':
                                                        _book['genre'] ?? '',
                                                    'quantity': newQuantity,
                                                    'addedAt':
                                                        FieldValue.serverTimestamp(),
                                                    'userId': user.uid,
                                                  }, SetOptions(merge: true));

                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    cartDoc.exists
                                                        ? 'Updated cart! Total quantity: $newQuantity'
                                                        : 'Added $quantity item(s) to cart!',
                                                  ),
                                                  backgroundColor: Colors.green,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                              setState(() {
                                                quantity = 1;
                                              });
                                            } catch (e) {
                                              print('Error adding to cart: $e');
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Failed to add to cart: ${e.toString()}',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            }
                                          }
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.shopping_cart_outlined,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          (_book['stockQuantity'] ?? 0) > 0
                                              ? 'Add to Cart'
                                              : 'Out of Stock',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: isTablet ? 16 : 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // View Cart Button
                              Container(
                                height: isTablet ? 56 : 48,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.purple.shade600,
                                      Colors.purple.shade800,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.purple.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const CartPage(),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isTablet ? 20 : 16,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.shopping_cart,
                                    color: Colors.white,
                                    size: isTablet ? 24 : 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // You May Like Section
                      if (_book['genre'] != null) ...[
                        Row(
                          children: [
                            Container(width: 4, height: 20, color: Colors.blue),
                            const SizedBox(width: 8),
                            Text(
                              'You may also like',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 20 : 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (loadingRecommendations)
                          const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue,
                              ),
                            ),
                          )
                        else if (recommendedBooks.isEmpty)
                          Center(
                            child: Text(
                              'No similar books found',
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: isTablet ? 280 : 240,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: recommendedBooks.length,
                              itemBuilder: (context, index) {
                                final book = recommendedBooks[index];
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            BookDetailsPage(book: book),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: isTablet ? 140 : 120,
                                    margin: EdgeInsets.only(
                                      right: 16,
                                      left: index == 0 ? 0 : 0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Image.network(
                                                book['coverImage'] ??
                                                    'https://via.placeholder.com/300',
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return Container(
                                                        color: Colors.grey[700],
                                                        child: const Center(
                                                          child: Icon(
                                                            Icons.book,
                                                            color:
                                                                Colors.white54,
                                                            size: 40,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          book['title'] ?? 'Unknown Title',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: isTablet ? 14 : 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          book['author'] ?? 'Unknown Author',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white60,
                                            fontSize: isTablet ? 12 : 10,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Container(width: 4, height: 20, color: Colors.blue),
                            const SizedBox(width: 8),
                            Text(
                              'Reviews & Ratings',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: isTablet ? 20 : 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 🔹 Review Input
                        FirebaseAuth.instance.currentUser != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: List.generate(5, (index) {
                                      return IconButton(
                                        icon: Icon(
                                          index < _selectedRating
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.amber,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _selectedRating = index + 1;
                                          });
                                        },
                                      );
                                    }),
                                  ),
                                  TextField(
                                    controller: _reviewController,
                                    maxLines: 3,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: "Write your review...",
                                      hintStyle: const TextStyle(
                                        color: Colors.white54,
                                      ),
                                      filled: true,
                                      fillColor: Colors.white12,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: _submitReview,
                                    child: const Text("Submit Review"),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                              )
                            : ElevatedButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => LoginPage(),
                                    ),
                                  );
                                },
                                child: Text('Login to write review'),
                              ),

                        // 🔹 Reviews List
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('Books')
                              .doc(widget.book['id'])
                              .collection('Reviews')
                              .orderBy('createdAt', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            final reviews = snapshot.data!.docs;
                            if (reviews.isEmpty) {
                              return const Text(
                                "No reviews yet. Be the first!",
                                style: TextStyle(color: Colors.white70),
                              );
                            }

                            return Column(
                              children: reviews.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final reviewId = doc.id;
                                final isOwner =
                                    FirebaseAuth.instance.currentUser?.uid ==
                                    data['usersId'];

                                return StreamBuilder<QuerySnapshot>(
                                  stream: doc.reference
                                      .collection('Likes')
                                      .snapshots(),
                                  builder: (context, likeSnapshot) {
                                    final likeCount =
                                        likeSnapshot.data?.docs.length ?? 0;
                                    final userLiked =
                                        likeSnapshot.data?.docs.any(
                                          (d) =>
                                              d.id ==
                                              FirebaseAuth
                                                  .instance
                                                  .currentUser
                                                  ?.uid,
                                        ) ??
                                        false;

                                    return Card(
                                      color: Colors.white12,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundImage:
                                              data['profilePicture'] != null &&
                                                  data['profilePicture']
                                                      .toString()
                                                      .isNotEmpty
                                              ? NetworkImage(
                                                  data['profilePicture'],
                                                )
                                              : null,
                                          child: data['profilePicture'] == null
                                              ? const Icon(
                                                  Icons.person,
                                                  color: Colors.white,
                                                )
                                              : null,
                                        ),
                                        title: Text(
                                          data['name'] ?? "Users",
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildStars(data['rating'] ?? 0),
                                            const SizedBox(height: 4),
                                            Text(
                                              data['review'] ?? "",
                                              style: const TextStyle(
                                                color: Colors.white70,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              data['createdAt'] != null
                                                  ? DateFormat(
                                                      'dd MMM yyyy, hh:mm a',
                                                    ).format(
                                                      (data['createdAt']
                                                              as Timestamp)
                                                          .toDate(),
                                                    )
                                                  : "",
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.white54,
                                              ),
                                            ),
                                            if (isOwner)
                                              Row(
                                                children: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        _showEditDialog(
                                                          reviewId,
                                                          data['review'] ?? "",
                                                          data['rating'] ?? 0,
                                                        ),
                                                    child: const Text(
                                                      "Edit",
                                                      style: TextStyle(
                                                        color: Colors.blue,
                                                      ),
                                                    ),
                                                  ),
                                                  TextButton(
                                                    onPressed: () =>
                                                        _deleteReview(reviewId),
                                                    child: const Text(
                                                      "Delete",
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: Icon(
                                                userLiked
                                                    ? Icons.thumb_up
                                                    : Icons
                                                          .thumb_up_alt_outlined,
                                                color: Colors.blue,
                                              ),
                                              onPressed: () =>
                                                  _toggleLike(reviewId),
                                            ),
                                            Text(
                                              likeCount.toString(),
                                              style: const TextStyle(
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
