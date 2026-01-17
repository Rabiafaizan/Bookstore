
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/Authentication/UserRegisterPage.dart';
import 'package:bookapp/UserArea/BookDetailsPage.dart';
import 'package:bookapp/UserArea/CategoryBooksPage.dart';
import 'package:bookapp/UserArea/CartPage.dart';
import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/WishlistPage.dart';
import 'package:bookapp/UserArea/custom_bottom_navigation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bookapp/UserArea/UpdateProfilePage.dart';

class Home extends StatefulWidget {
  const Home({Key? key}) : super(key: key);
  @override
  _HomeState createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String userName = "Guest";
  String profilePictureUrl = 'assets/Images/Default.jpg';
  bool isLoading = true;
  String _selectedSort = 'title';
  String? _selectedGenre;
  List<String> _genres = [];
  int _currentBottomIndex = 0;
  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  final List<String> bannerImages = [
    'assets/Images/banner1.jpg',
    'assets/Images/banner2.jpg',
    'assets/Images/banner3.jpg',
    'assets/Images/banner4.jpg',
  ];
  final List<Color> categoryColors = [
    Colors.purple.shade400,
    Colors.pink.shade400,
    Colors.indigo.shade400,
    Colors.cyan.shade400,
    Colors.green.shade400,
    Colors.orange.shade400,
    Colors.blue.shade400,
    Colors.red.shade400,
  ];

  // Profile data
  String getGreeting() {
    int hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return "Good Morning";
    } else if (hour >= 12 && hour < 17) {
      return "Good Afternoon";
    } else if (hour >= 17 && hour < 20) {
      return "Good Evening";
    } else {
      return "Good Night";
    }
  }

  final ValueNotifier<int> _currentCarouselIndex = ValueNotifier<int>(0);
  final CarouselSliderController carouselController =
      CarouselSliderController();

  @override
  void initState() {
    super.initState();
    // Fetch genres from Firestore
    FirebaseFirestore.instance.collection('MainCategory').get().then((
      snapshot,
    ) {
      setState(() {
        _genres = snapshot.docs
            .map((doc) => doc['categoryName'] as String)
            .toList();
        print('Fetched Genres: $_genres');
      });
    });
    _fetchUserData();
  }

  // Fetch user data from Firestore
  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection("Users")
            .doc(user.email)
            .get();
        if (userDoc.exists) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;
          setState(() {
            userName = userData['name'] ?? "Guest";
            profilePictureUrl = userData['profilePicture'] ?? profilePictureUrl;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      } catch (e) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching user data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Handle logout
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    setState(() {
      userName = "Guest";
      profilePictureUrl =
          'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?ixlib=rb-4.0.3&auto=format&fit=crop&w=100&q=80';
    });
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logged out successfully'),
        backgroundColor: Colors.black,
      ),
    );
  }

  // Filter books based on search query
  List<DocumentSnapshot> _filterBooks(List<DocumentSnapshot> books) {
    if (_searchQuery.isEmpty) {
      return books;
    }

    return books.where((doc) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return false;

      final title = (data['title'] ?? '').toString().toLowerCase();
      final author = (data['author'] ?? '').toString().toLowerCase();
      final genre = (data['genre'] ?? '').toString().toLowerCase();

      return title.contains(_searchQuery) ||
          author.contains(_searchQuery) ||
          genre.contains(_searchQuery);
    }).toList();
  }

  @override
  void dispose() {
    _currentCarouselIndex.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final isSmallScreen = size.height < 700;
    return Scaffold(
      backgroundColor: Color(0xFF141413),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F0F),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Text(
              getGreeting(),
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            Text(
              ', $userName ',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            PopupMenuButton<String>(
              offset: const Offset(0, 50),
              color: Color.fromARGB(255, 50, 50, 50),
              elevation: 8,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              itemBuilder: (BuildContext context) {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  return [
                    PopupMenuItem<String>(
                      value: 'profile',
                      enabled: false,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person,
                            color: Colors.white70,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              userName,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(height: 1),
                    PopupMenuItem<String>(
                      value: 'update_profile',
                      child: Row(
                        children: [
                          Text(
                            'Update Profile',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'view_cart',
                      child: Row(
                        children: [
                          Text(
                            'View Cart',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'logout',
                      child: Row(
                        children: [
                          Text(
                            'Logout',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.red,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                } else {
                  return [
                    PopupMenuItem<String>(
                      value: 'login',
                      child: Row(
                        children: [
                          const Icon(Icons.login, color: Colors.blue, size: 22),
                          const SizedBox(width: 12),
                          Text(
                            'Login',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'register',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_add,
                            color: Colors.blue,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Register',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                }
              },
              onSelected: (value) {
                if (value == 'logout') {
                  _logout();
                } else if (value == 'login') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  );
                } else if (value == 'register') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UserRegisterPage()),
                  );
                } else if (value == 'update_profile') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UpdateProfilePage(
                        currentName: userName,
                        currentProfilePicture: profilePictureUrl,
                      ),
                    ),
                  ).then((_) => _fetchUserData());
                } else if (value == 'view_cart') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartPage()),
                  );
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade300.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: isLoading
                    ? CircleAvatar(
                        radius: isTablet ? 24 : 20,
                        backgroundColor: Colors.grey[300],
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : CircleAvatar(
                        radius: isTablet ? 24 : 20,
                        backgroundImage: NetworkImage(profilePictureUrl),
                      ),
              ),
            ),
            const SizedBox(width: 12.0),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0F0F), Color(0xFF0F0F0F), Color(0xFF0F0F0F)],
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height:
                    AppBar().preferredSize.height +
                    MediaQuery.of(context).padding.top,
              ),
              // Enhanced Search Bar
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 32.0 : 16.0,
                  vertical: isSmallScreen ? 12.0 : 16.0,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(0xFF181818),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF0D0D0D),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                        _isSearching = value.isNotEmpty;
                      });
                    },
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: isTablet ? 16 : 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by title, author, or genre...',
                      hintStyle: GoogleFonts.poppins(
                        color: Color.fromARGB(255, 81, 80, 80),
                        fontSize: isTablet ? 16 : 14,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: _isSearching
                            ? Colors.blue
                            : Color.fromARGB(255, 81, 80, 80),
                        size: isTablet ? 24 : 24,
                      ),
                      suffixIcon: _isSearching
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: Colors.white70,
                                size: isTablet ? 20 : 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _isSearching = false;
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: isTablet ? 14 : 12,
                        horizontal: 16,
                      ),
                    ),
                  ),
                ),
              ),
              // Carousel Banner
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Column(
                  children: [
                    CarouselSlider(
                      carouselController: carouselController,
                      options: CarouselOptions(
                        height: isTablet
                            ? 300
                            : isSmallScreen
                            ? 180
                            : 220,
                        autoPlay: true,
                        autoPlayInterval: const Duration(seconds: 4),
                        enlargeCenterPage: true,
                        aspectRatio: 16 / 9,
                        viewportFraction: 0.87,
                        enableInfiniteScroll: true,
                        scrollDirection: Axis.horizontal,
                        pauseAutoPlayOnTouch: true,
                        pauseAutoPlayOnManualNavigate: true,
                        onPageChanged: (index, reason) {
                          _currentCarouselIndex.value = index;
                        },
                      ),
                      items: bannerImages.map((imageUrl) {
                        return Builder(
                          builder: (BuildContext context) {
                            return Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 15,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    Colors.blue.shade400,
                                                    Colors.purple.shade600,
                                                  ],
                                                ),
                                              ),
                                              child: Center(
                                                child: Icon(
                                                  Icons.image,
                                                  color: Colors.white,
                                                  size: isTablet ? 40 : 30,
                                                ),
                                              ),
                                            );
                                          },
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            Colors.black.withOpacity(0.4),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    ValueListenableBuilder<int>(
                      valueListenable: _currentCarouselIndex,
                      builder: (context, currentIndex, child) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: bannerImages.asMap().entries.map((entry) {
                            return GestureDetector(
                              onTap: () {
                                carouselController.animateToPage(entry.key);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: currentIndex == entry.key ? 24 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: currentIndex == entry.key
                                      ? Colors.blue.shade400
                                      : Colors.white.withOpacity(0.4),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              // Categories Section
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 32.0 : 16.0,
                  vertical: 8.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: isTablet ? 24 : 20,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Genre',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: isTablet ? 24 : 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('MainCategory')
                          .orderBy('Mainid')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.blue,
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          print('Categories Error: ${snapshot.error}');
                          return Center(
                            child: Text(
                              'Error loading categories',
                              style: GoogleFonts.poppins(
                                color: Colors.red,
                                fontSize: isTablet ? 16 : 14,
                              ),
                            ),
                          );
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              'No categories available',
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: isTablet ? 16 : 14,
                              ),
                            ),
                          );
                        }
                        final categories = snapshot.data!.docs;
                        return SizedBox(
                          height: isTablet ? 140 : 120,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              final category =
                                  categories[index].data()
                                      as Map<String, dynamic>;
                              final color =
                                  categoryColors[index % categoryColors.length];
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CategoryBooksPage(
                                        categoryName: category['categoryName'],
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: isTablet ? 110 : 90,
                                  margin: EdgeInsets.only(
                                    right: 12,
                                    left: index == 0 ? 0 : 0,
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        height: isTablet ? 80 : 70,
                                        width: isTablet ? 80 : 70,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: color.withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: Image.network(
                                            category['CategoryImage'] ??
                                                'https://via.placeholder.com/200',
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                        colors: [
                                                          color.withOpacity(
                                                            0.8,
                                                          ),
                                                          color,
                                                        ],
                                                      ),
                                                    ),
                                                    child: Center(
                                                      child: Icon(
                                                        Icons.category,
                                                        color: Colors.white,
                                                        size: isTablet
                                                            ? 30
                                                            : 25,
                                                      ),
                                                    ),
                                                  );
                                                },
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        category['categoryName'] ?? 'Unknown',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: isTablet ? 13 : 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Books Sections
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFF141413),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // New Arrivals Section
                    Padding(
                      padding: EdgeInsets.all(isTablet ? 32.0 : 20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: isTablet ? 24 : 20,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'New Arrivals',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: isTablet ? 24 : 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('Books')
                                .orderBy('createdDate', descending: true)
                                .limit(5)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.blue,
                                  ),
                                );
                              }
                              if (snapshot.hasError) {
                                print('New Arrivals Error: ${snapshot.error}');
                                return Center(
                                  child: Text(
                                    'Error loading new arrivals: ${snapshot.error}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red,
                                      fontSize: isTablet ? 16 : 14,
                                    ),
                                  ),
                                );
                              }
                              if (!snapshot.hasData ||
                                  snapshot.data!.docs.isEmpty) {
                                return Center(
                                  child: Text(
                                    'Koi new books nahi hain',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: isTablet ? 16 : 14,
                                    ),
                                  ),
                                );
                              }
                              final books = snapshot.data!.docs;
                              return SizedBox(
                                height: isTablet ? 280 : 220,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: books.length,
                                  itemBuilder: (context, index) {
                                    final bookData =
                                        books[index].data()
                                            as Map<String, dynamic>;
                                    final book = {
                                      ...bookData,
                                      'id': books[index].id,
                                    };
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
                                        margin: const EdgeInsets.only(
                                          right: 16,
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
                                                      offset: const Offset(
                                                        0,
                                                        4,
                                                      ),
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
                                                            color: Colors
                                                                .grey[700],
                                                            child: const Center(
                                                              child: Icon(
                                                                Icons.book,
                                                                color: Colors
                                                                    .white54,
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
                                              book['author'] ??
                                                  'Unknown Author',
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
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    // Bestsellers Section
                    Padding(
                      padding: EdgeInsets.all(isTablet ? 32.0 : 20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: isTablet ? 24 : 20,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Bestsellers',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: isTablet ? 24 : 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('Books')
                                .where('isBestseller', isEqualTo: true)
                                .limit(5)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.blue,
                                  ),
                                );
                              }
                              if (snapshot.hasError) {
                                print('Bestsellers Error: ${snapshot.error}');
                                return Center(
                                  child: Text(
                                    'Error loading bestsellers: ${snapshot.error}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red,
                                      fontSize: isTablet ? 16 : 14,
                                    ),
                                  ),
                                );
                              }
                              if (!snapshot.hasData ||
                                  snapshot.data!.docs.isEmpty) {
                                return Center(
                                  child: Text(
                                    'Koi bestsellers nahi hain',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: isTablet ? 16 : 14,
                                    ),
                                  ),
                                );
                              }
                              final books = snapshot.data!.docs;
                              return SizedBox(
                                height: isTablet ? 280 : 220,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: books.length,
                                  itemBuilder: (context, index) {
                                    final bookData =
                                        books[index].data()
                                            as Map<String, dynamic>;
                                    final book = {
                                      ...bookData,
                                      'id': books[index].id,
                                    };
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
                                        margin: const EdgeInsets.only(
                                          right: 16,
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
                                                      offset: const Offset(
                                                        0,
                                                        4,
                                                      ),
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
                                                            color: Colors
                                                                .grey[700],
                                                            child: const Center(
                                                              child: Icon(
                                                                Icons.book,
                                                                color: Colors
                                                                    .white54,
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
                                              book['author'] ??
                                                  'Unknown Author',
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
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    // All Books Section
                    Padding(
                      padding: EdgeInsets.all(isTablet ? 32.0 : 20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Enhanced Header with better responsive styling
                          Container(
                            padding: EdgeInsets.symmetric(
                              vertical: isTablet ? 16 : 12,
                              horizontal: isTablet ? 8 : 4,
                            ),
                            child: Column(
                              children: [
                                if (size.width < 500) ...[
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 4,
                                            height: isTablet ? 28 : 24,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Colors.blue.shade400,
                                                  Colors.purple.shade400,
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'All Books',
                                                  style: GoogleFonts.inter(
                                                    color: Colors.white,
                                                    fontSize: isTablet
                                                        ? 28
                                                        : size.width < 350
                                                        ? 20
                                                        : 24,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(
                                              0.1,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 4,
                                                    ),
                                                child: DropdownButton<String>(
                                                  value: _selectedSort,
                                                  dropdownColor: const Color(
                                                    0xFF1A1A1A,
                                                  ),
                                                  icon: Icon(
                                                    Icons.expand_more,
                                                    color: Colors.white70,
                                                    size: isTablet ? 20 : 16,
                                                  ),
                                                  underline: const SizedBox(),
                                                  isExpanded: true,
                                                  style: GoogleFonts.poppins(
                                                    color: Colors.white,
                                                    fontSize: isTablet
                                                        ? 14
                                                        : 11,
                                                  ),
                                                  items: [
                                                    DropdownMenuItem(
                                                      value: 'title',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.sort_by_alpha,
                                                            size: 14,
                                                            color:
                                                                Colors.white70,
                                                          ),
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Text('Title'),
                                                        ],
                                                      ),
                                                    ),
                                                    DropdownMenuItem(
                                                      value: 'averageRating',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.star,
                                                            size: 14,
                                                            color:
                                                                Colors.white70,
                                                          ),
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Text('Rating'),
                                                        ],
                                                      ),
                                                    ),
                                                    DropdownMenuItem(
                                                      value: 'createdDate',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.access_time,
                                                            size: 14,
                                                            color:
                                                                Colors.white70,
                                                          ),
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Text('Date'),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                  onChanged: (value) {
                                                    setState(() {
                                                      _selectedSort = value!;
                                                    });
                                                  },
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            // Filter Button
                                            GestureDetector(
                                              onTap: () {
                                                showDialog(
                                                  context: context,
                                                  builder: (context) => AlertDialog(
                                                    backgroundColor:
                                                        const Color(0xFF1A1A1A),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                    title: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.filter_list,
                                                          color: Colors.blue,
                                                          size: isTablet
                                                              ? 24
                                                              : 20,
                                                        ),
                                                        const SizedBox(
                                                          width: 12,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            'Filter by Genre',
                                                            style:
                                                                GoogleFonts.inter(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize:
                                                                      isTablet
                                                                      ? 20
                                                                      : 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    content: Container(
                                                      width: double.maxFinite,
                                                      constraints:
                                                          BoxConstraints(
                                                            maxWidth:
                                                                size.width *
                                                                0.9,
                                                          ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      16,
                                                                  vertical: 8,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: Colors
                                                                  .white
                                                                  .withOpacity(
                                                                    0.1,
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    12,
                                                                  ),
                                                              border: Border.all(
                                                                color: Colors
                                                                    .white
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                              ),
                                                            ),
                                                            child: DropdownButton<String>(
                                                              isExpanded: true,
                                                              dropdownColor:
                                                                  const Color(
                                                                    0xFF1A1A1A,
                                                                  ),
                                                              value:
                                                                  _selectedGenre,
                                                              hint: Text(
                                                                'Select Genre',
                                                                style: GoogleFonts.poppins(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize:
                                                                      isTablet
                                                                      ? 14
                                                                      : 12,
                                                                ),
                                                              ),
                                                              underline:
                                                                  const SizedBox(),
                                                              items: [
                                                                DropdownMenuItem(
                                                                  value: null,
                                                                  child: Row(
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .clear_all,
                                                                        size:
                                                                            16,
                                                                        color: Colors
                                                                            .white70,
                                                                      ),
                                                                      const SizedBox(
                                                                        width:
                                                                            8,
                                                                      ),
                                                                      Text(
                                                                        'All Genres',
                                                                        style: GoogleFonts.poppins(
                                                                          color:
                                                                              Colors.white,
                                                                          fontSize:
                                                                              isTablet
                                                                              ? 14
                                                                              : 12,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                ..._genres.map(
                                                                  (
                                                                    genre,
                                                                  ) => DropdownMenuItem(
                                                                    value:
                                                                        genre,
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .category,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              Colors.blue,
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Expanded(
                                                                          child: Text(
                                                                            genre,
                                                                            style: GoogleFonts.poppins(
                                                                              color: Colors.white,
                                                                              fontSize: isTablet
                                                                                  ? 14
                                                                                  : 12,
                                                                            ),
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                              onChanged: (value) {
                                                                setState(() {
                                                                  _selectedGenre =
                                                                      value;
                                                                });
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                          if (_selectedGenre !=
                                                              null) ...[
                                                            const SizedBox(
                                                              height: 16,
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        12,
                                                                    vertical: 8,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: Colors
                                                                    .blue
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      20,
                                                                    ),
                                                                border: Border.all(
                                                                  color: Colors
                                                                      .blue
                                                                      .withOpacity(
                                                                        0.3,
                                                                      ),
                                                                ),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .check_circle,
                                                                    size: 16,
                                                                    color: Colors
                                                                        .blue,
                                                                  ),
                                                                  const SizedBox(
                                                                    width: 8,
                                                                  ),
                                                                  Expanded(
                                                                    child: Text(
                                                                      'Filtered: $_selectedGenre',
                                                                      style: GoogleFonts.poppins(
                                                                        color: Colors
                                                                            .blue,
                                                                        fontSize:
                                                                            12,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                      ),
                                                                      overflow:
                                                                          TextOverflow
                                                                              .ellipsis,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                            ),
                                                        style: TextButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.blue
                                                                  .withOpacity(
                                                                    0.1,
                                                                  ),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                        ),
                                                        child: Text(
                                                          'Done',
                                                          style:
                                                              GoogleFonts.poppins(
                                                                color:
                                                                    Colors.blue,
                                                                fontSize:
                                                                    isTablet
                                                                    ? 14
                                                                    : 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _selectedGenre != null
                                                      ? Colors.blue.withOpacity(
                                                          0.2,
                                                        )
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Stack(
                                                  children: [
                                                    Icon(
                                                      Icons.tune,
                                                      color:
                                                          _selectedGenre != null
                                                          ? Colors.blue
                                                          : Colors.white70,
                                                      size: isTablet ? 20 : 16,
                                                    ),
                                                    if (_selectedGenre != null)
                                                      Positioned(
                                                        right: -2,
                                                        top: -2,
                                                        child: Container(
                                                          width: 8,
                                                          height: 8,
                                                          decoration:
                                                              BoxDecoration(
                                                                color:
                                                                    Colors.blue,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  // Row layout for larger screens
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      // Title with gradient accent
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              height: isTablet ? 28 : 24,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Colors.blue.shade400,
                                                    Colors.purple.shade400,
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'All Books',
                                                    style: GoogleFonts.inter(
                                                      color: Colors.white,
                                                      fontSize: isTablet
                                                          ? 28
                                                          : 24,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: -0.5,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Discover your next favorite read',
                                                    style: GoogleFonts.poppins(
                                                      color: Colors.white60,
                                                      fontSize: isTablet
                                                          ? 14
                                                          : 12,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      // Enhanced Filter Controls
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(
                                              0.1,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // Sort Dropdown
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              child: DropdownButton<String>(
                                                value: _selectedSort,
                                                dropdownColor: const Color(
                                                  0xFF1A1A1A,
                                                ),
                                                icon: Icon(
                                                  Icons.expand_more,
                                                  color: Colors.white70,
                                                  size: isTablet ? 20 : 18,
                                                ),
                                                underline: const SizedBox(),
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontSize: isTablet ? 14 : 12,
                                                ),
                                                items: [
                                                  DropdownMenuItem(
                                                    value: 'title',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.sort_by_alpha,
                                                          size: 16,
                                                          color: Colors.white70,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Text('Title'),
                                                      ],
                                                    ),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: 'averageRating',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.star,
                                                          size: 16,
                                                          color: Colors.white70,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Text('Rating'),
                                                      ],
                                                    ),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: 'createdDate',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.access_time,
                                                          size: 16,
                                                          color: Colors.white70,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Text('Date'),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                                onChanged: (value) {
                                                  setState(() {
                                                    _selectedSort = value!;
                                                  });
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            // Filter Button
                                            GestureDetector(
                                              onTap: () {
                                                showDialog(
                                                  context: context,
                                                  builder: (context) => AlertDialog(
                                                    backgroundColor:
                                                        const Color(0xFF1A1A1A),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                    title: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.filter_list,
                                                          color: Colors.blue,
                                                          size: isTablet
                                                              ? 24
                                                              : 20,
                                                        ),
                                                        const SizedBox(
                                                          width: 12,
                                                        ),
                                                        Text(
                                                          'Filter by Genre',
                                                          style:
                                                              GoogleFonts.inter(
                                                                color: Colors
                                                                    .white,
                                                                fontSize:
                                                                    isTablet
                                                                    ? 20
                                                                    : 18,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                    content: Container(
                                                      width: double.maxFinite,
                                                      constraints:
                                                          BoxConstraints(
                                                            maxWidth:
                                                                size.width *
                                                                0.9,
                                                          ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Container(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      16,
                                                                  vertical: 8,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: Colors
                                                                  .white
                                                                  .withOpacity(
                                                                    0.1,
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    12,
                                                                  ),
                                                              border: Border.all(
                                                                color: Colors
                                                                    .white
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                              ),
                                                            ),
                                                            child: DropdownButton<String>(
                                                              isExpanded: true,
                                                              dropdownColor:
                                                                  const Color(
                                                                    0xFF1A1A1A,
                                                                  ),
                                                              value:
                                                                  _selectedGenre,
                                                              hint: Text(
                                                                'Select Genre',
                                                                style: GoogleFonts.poppins(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize:
                                                                      isTablet
                                                                      ? 14
                                                                      : 12,
                                                                ),
                                                              ),
                                                              underline:
                                                                  const SizedBox(),
                                                              items: [
                                                                DropdownMenuItem(
                                                                  value: null,
                                                                  child: Row(
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .clear_all,
                                                                        size:
                                                                            16,
                                                                        color: Colors
                                                                            .white70,
                                                                      ),
                                                                      const SizedBox(
                                                                        width:
                                                                            8,
                                                                      ),
                                                                      Text(
                                                                        'All Genres',
                                                                        style: GoogleFonts.poppins(
                                                                          color:
                                                                              Colors.white,
                                                                          fontSize:
                                                                              isTablet
                                                                              ? 14
                                                                              : 12,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                ..._genres.map(
                                                                  (
                                                                    genre,
                                                                  ) => DropdownMenuItem(
                                                                    value:
                                                                        genre,
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .category,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              Colors.blue,
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Expanded(
                                                                          child: Text(
                                                                            genre,
                                                                            style: GoogleFonts.poppins(
                                                                              color: Colors.white,
                                                                              fontSize: isTablet
                                                                                  ? 14
                                                                                  : 12,
                                                                            ),
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                              onChanged: (value) {
                                                                setState(() {
                                                                  _selectedGenre =
                                                                      value;
                                                                });
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                          if (_selectedGenre !=
                                                              null) ...[
                                                            const SizedBox(
                                                              height: 16,
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        12,
                                                                    vertical: 8,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: Colors
                                                                    .blue
                                                                    .withOpacity(
                                                                      0.2,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      20,
                                                                    ),
                                                                border: Border.all(
                                                                  color: Colors
                                                                      .blue
                                                                      .withOpacity(
                                                                        0.3,
                                                                      ),
                                                                ),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .check_circle,
                                                                    size: 16,
                                                                    color: Colors
                                                                        .blue,
                                                                  ),
                                                                  const SizedBox(
                                                                    width: 8,
                                                                  ),
                                                                  Expanded(
                                                                    child: Text(
                                                                      'Filtered: $_selectedGenre',
                                                                      style: GoogleFonts.poppins(
                                                                        color: Colors
                                                                            .blue,
                                                                        fontSize:
                                                                            12,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                      ),
                                                                      overflow:
                                                                          TextOverflow
                                                                              .ellipsis,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                            ),
                                                        style: TextButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.blue
                                                                  .withOpacity(
                                                                    0.1,
                                                                  ),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                        ),
                                                        child: Text(
                                                          'Done',
                                                          style:
                                                              GoogleFonts.poppins(
                                                                color:
                                                                    Colors.blue,
                                                                fontSize:
                                                                    isTablet
                                                                    ? 14
                                                                    : 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _selectedGenre != null
                                                      ? Colors.blue.withOpacity(
                                                          0.2,
                                                        )
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Stack(
                                                  children: [
                                                    Icon(
                                                      Icons.tune,
                                                      color:
                                                          _selectedGenre != null
                                                          ? Colors.blue
                                                          : Colors.white70,
                                                      size: isTablet ? 20 : 18,
                                                    ),
                                                    if (_selectedGenre != null)
                                                      Positioned(
                                                        right: -2,
                                                        top: -2,
                                                        child: Container(
                                                          width: 8,
                                                          height: 8,
                                                          decoration:
                                                              BoxDecoration(
                                                                color:
                                                                    Colors.blue,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(
                            height: isTablet ? 16 : 12,
                          ),
                          // Books Grid with enhanced responsive design
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('Books')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return Center(
                                  child: Container(
                                    padding: EdgeInsets.all(isTablet ? 40 : 32),
                                    child: Column(
                                      children: [
                                        CircularProgressIndicator(
                                          color: Colors.blue,
                                          strokeWidth: 3,
                                        ),
                                        SizedBox(height: isTablet ? 16 : 12),
                                        Text(
                                          'Loading amazing books...',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white70,
                                            fontSize: isTablet ? 14 : 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              if (snapshot.hasError) {
                                return Center(
                                  child: Container(
                                    margin: EdgeInsets.symmetric(
                                      horizontal: isTablet ? 32 : 16,
                                    ),
                                    padding: EdgeInsets.all(isTablet ? 24 : 20),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.red.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.error_outline,
                                          color: Colors.red,
                                          size: isTablet ? 40 : 32,
                                        ),
                                        SizedBox(height: isTablet ? 12 : 8),
                                        Text(
                                          'Oops! Something went wrong',
                                          style: GoogleFonts.inter(
                                            color: Colors.red,
                                            fontSize: isTablet ? 16 : 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          'Please try again later',
                                          style: GoogleFonts.poppins(
                                            color: Colors.red.withOpacity(0.8),
                                            fontSize: isTablet ? 12 : 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              if (!snapshot.hasData ||
                                  snapshot.data!.docs.isEmpty) {
                                return Center(
                                  child: Container(
                                    padding: EdgeInsets.all(isTablet ? 32 : 24),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(
                                            isTablet ? 24 : 20,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(
                                              0.05,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.library_books,
                                            color: Colors.white38,
                                            size: isTablet ? 60 : 48,
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 16 : 12),
                                        Text(
                                          'No books found',
                                          style: GoogleFonts.inter(
                                            color: Colors.white70,
                                            fontSize: isTablet ? 18 : 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          'Check back later for new arrivals',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white70,
                                            fontSize: isTablet ? 14 : 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              List<DocumentSnapshot<Object?>> allBooks = snapshot.data!.docs;
                              // Apply search filter first
                              allBooks = _filterBooks(allBooks);
                              // Then apply genre filter if selected
                              if (_selectedGenre != null &&
                                  _selectedGenre!.isNotEmpty) {
                                allBooks = allBooks.where((doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>?;
                                  return data != null &&
                                      data['genre'] == _selectedGenre;
                                }).toList();
                              }
                              // Apply sorting
                              allBooks.sort((a, b) {
                                final aData =
                                    a.data() as Map<String, dynamic>? ?? {};
                                final bData =
                                    b.data() as Map<String, dynamic>? ?? {};
                                switch (_selectedSort) {
                                  case 'title':
                                    final aTitle =
                                        aData['title']?.toString() ?? '';
                                    final bTitle =
                                        bData['title']?.toString() ?? '';
                                    return aTitle
                                        .toLowerCase()
                                        .compareTo(bTitle.toLowerCase());
                                  case 'averageRating':
                                    final aRating = aData['averageRating'] ?? 0;
                                    final bRating = bData['averageRating'] ?? 0;
                                    if (aRating is num && bRating is num) {
                                      return bRating.compareTo(aRating);
                                    }
                                    return 0;
                                  case 'createdDate':
                                    final aDate = aData['createdDate'];
                                    final bDate = bData['createdDate'];
                                    if (aDate is Timestamp &&
                                        bDate is Timestamp) {
                                      return bDate.compareTo(aDate);
                                    } else if (aDate is String &&
                                        bDate is String) {
                                      return bDate.compareTo(aDate);
                                    }
                                    return 0;
                                  default:
                                    return 0;
                                }
                              });
                              // Show search results message if searching
                              if (_isSearching && allBooks.isEmpty) {
                                return Center(
                                  child: Container(
                                    margin: EdgeInsets.symmetric(
                                      horizontal: isTablet ? 24 : 16,
                                    ),
                                    padding: EdgeInsets.all(isTablet ? 32 : 24),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(
                                            isTablet ? 20 : 16,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withOpacity(
                                              0.1,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.search_off,
                                            color: Colors.orange,
                                            size: isTablet ? 48 : 40,
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 16 : 12),
                                        Text(
                                          'No books found for "$_searchQuery"',
                                          style: GoogleFonts.inter(
                                            color: Colors.white,
                                            fontSize: isTablet ? 18 : 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: isTablet ? 8 : 6),
                                        Text(
                                          'Try searching with different keywords',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white60,
                                            fontSize: isTablet ? 14 : 12,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: isTablet ? 20 : 16),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchQuery = '';
                                              _isSearching = false;
                                            });
                                          },
                                          icon: Icon(
                                            Icons.clear,
                                            size: isTablet ? 18 : 16,
                                          ),
                                          label: Text(
                                            'Clear Search',
                                            style: GoogleFonts.poppins(
                                              fontSize: isTablet ? 14 : 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.blue,
                                            foregroundColor: Colors.white,
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isTablet ? 24 : 20,
                                              vertical: isTablet ? 12 : 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(25),
                                            ),
                                            elevation: 0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              // Show filtered results message if both search and genre filter applied
                              if (_isSearching &&
                                  _selectedGenre != null &&
                                  allBooks.isEmpty) {
                                return Center(
                                  child: Container(
                                    margin: EdgeInsets.symmetric(
                                      horizontal: isTablet ? 24 : 16,
                                    ),
                                    padding: EdgeInsets.all(isTablet ? 32 : 24),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(
                                            isTablet ? 20 : 16,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.search_off,
                                            color: Colors.red,
                                            size: isTablet ? 48 : 40,
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 16 : 12),
                                        Text(
                                          'No "$_selectedGenre" books found for "$_searchQuery"',
                                          style: GoogleFonts.inter(
                                            color: Colors.white,
                                            fontSize: isTablet ? 18 : 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: isTablet ? 8 : 6),
                                        Text(
                                          'Try different search terms or clear filters',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white60,
                                            fontSize: isTablet ? 14 : 12,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: isTablet ? 20 : 16),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchQuery = '';
                                              _isSearching = false;
                                              _selectedGenre = null;
                                            });
                                          },
                                          icon: Icon(
                                            Icons.clear_all,
                                            size: isTablet ? 18 : 16,
                                          ),
                                          label: Text(
                                            'Clear All Filters',
                                            style: GoogleFonts.poppins(
                                              fontSize: isTablet ? 14 : 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.blue,
                                            foregroundColor: Colors.white,
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isTablet ? 24 : 20,
                                              vertical: isTablet ? 12 : 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(25),
                                            ),
                                            elevation: 0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              // Show search results count if searching
                              return Column(
                                children: [
                                  if (_isSearching)
                                    Container(
                                      margin: EdgeInsets.only(bottom: 16),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.blue.withOpacity(0.3),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.search,
                                            size: 16,
                                            color: Colors.blue,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Found ${allBooks.length} book${allBooks.length == 1 ? '' : 's'} for "$_searchQuery"',
                                            style: GoogleFonts.poppins(
                                              color: Colors.blue,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  // Books Grid
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: size.width >= 1200
                                          ? 4
                                          : size.width >= 900
                                          ? 3
                                          : size.width >= 600
                                          ? 3
                                          : size.width >= 400
                                          ? 2
                                          : 2,
                                      crossAxisSpacing: size.width >= 1200
                                          ? 24
                                          : size.width >= 900
                                          ? 20
                                          : size.width >= 600
                                          ? 16
                                          : size.width >= 400
                                          ? 14
                                          : 12,
                                      mainAxisSpacing: size.width >= 1200
                                          ? 28
                                          : size.width >= 900
                                          ? 24
                                          : size.width >= 600
                                          ? 20
                                          : size.width >= 400
                                          ? 18
                                          : 16,
                                      childAspectRatio: size.width >= 1200
                                          ? 0.68
                                          : size.width >= 900
                                          ? 0.65
                                          : size.width >= 600
                                          ? 0.61
                                          : size.width >= 400
                                          ? 0.58
                                          : 0.55,
                                    ),
                                    itemCount: allBooks.length,
                                    itemBuilder: (context, index) {
                                      final doc = allBooks[index];
                                      final bookData =
                                          doc.data() as Map<String, dynamic>;
                                      final book = {...bookData, 'id': doc.id};
                                      final hasRating =
                                          book['averageRating'] != null &&
                                          book['averageRating'] is num &&
                                          (book['averageRating'] as num) > 0;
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
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.05),
                                            borderRadius: BorderRadius.circular(
                                              size.width < 400 ? 12 : 16,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.3,
                                                ),
                                                blurRadius:
                                                    size.width < 400 ? 15 : 20,
                                                offset: Offset(
                                                  0,
                                                  size.width < 400 ? 6 : 8,
                                                ),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Enhanced Book Cover
                                              Expanded(
                                                flex: 3,
                                                child: Container(
                                                  margin: EdgeInsets.all(
                                                    size.width < 400 ? 8 : 12,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      size.width < 400 ? 8 : 12,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withOpacity(0.4),
                                                        blurRadius:
                                                            size.width < 400
                                                                ? 8
                                                                : 12,
                                                        offset: Offset(
                                                          0,
                                                          size.width < 400
                                                              ? 4
                                                              : 6,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                          size.width < 400
                                                              ? 8
                                                              : 12,
                                                        ),
                                                        child: Image.network(
                                                          book['coverImage'] ??
                                                              'https://via.placeholder.com/300',
                                                          fit: BoxFit.cover,
                                                          width: double.infinity,
                                                          height: double.infinity,
                                                          errorBuilder: (context,
                                                              error, stackTrace) {
                                                            return Container(
                                                              decoration:
                                                                  BoxDecoration(
                                                                gradient:
                                                                    LinearGradient(
                                                                  begin: Alignment
                                                                      .topLeft,
                                                                  end: Alignment
                                                                      .bottomRight,
                                                                  colors: [
                                                                    Colors.grey
                                                                        .shade800,
                                                                    Colors.grey
                                                                        .shade900,
                                                                  ],
                                                                ),
                                                              ),
                                                              child: Center(
                                                                child: Column(
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .center,
                                                                  children: [
                                                                    Icon(
                                                                      Icons
                                                                          .menu_book,
                                                                      color: Colors
                                                                          .white54,
                                                                      size: size
                                                                              .width <
                                                                          400
                                                                          ? 24
                                                                          : isTablet
                                                                          ? 40
                                                                          : 32,
                                                                    ),
                                                                    SizedBox(
                                                                      height:
                                                                          size.width <
                                                                              400
                                                                          ? 4
                                                                          : 8,
                                                                    ),
                                                                    Text(
                                                                      'Book Cover',
                                                                      style: GoogleFonts.poppins(
                                                                        color: Colors
                                                                            .white38,
                                                                        fontSize:
                                                                            size.width <
                                                                                400
                                                                            ? 8
                                                                            : isTablet
                                                                            ? 12
                                                                            : 10,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            );
                                                          },
                                                        ),
                                                      ),
                                                      // Enhanced Rating Badge
                                                      if (hasRating)
                                                        Positioned(
                                                          top: size.width < 400
                                                              ? 4
                                                              : 8,
                                                          right: size.width < 400
                                                              ? 4
                                                              : 8,
                                                          child: Container(
                                                            padding:
                                                                EdgeInsets.symmetric(
                                                              horizontal:
                                                                  size.width <
                                                                      400
                                                                  ? 6
                                                                  : 8,
                                                              vertical:
                                                                  size.width <
                                                                      400
                                                                  ? 2
                                                                  : 4,
                                                            ),
                                                            decoration: BoxDecoration(
                                                              gradient: LinearGradient(
                                                                colors: [
                                                                  Colors.black
                                                                      .withOpacity(
                                                                    0.8,
                                                                  ),
                                                                  Colors.black
                                                                      .withOpacity(
                                                                    0.6,
                                                                  ),
                                                                ],
                                                              ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                size.width < 400
                                                                    ? 8
                                                                    : 12,
                                                              ),
                                                              border: Border.all(
                                                                color: Colors.amber
                                                                    .withOpacity(
                                                                  0.3,
                                                                ),
                                                              ),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                Icon(
                                                                  Icons.star,
                                                                  color: Colors
                                                                      .amber,
                                                                  size: size
                                                                          .width <
                                                                      400
                                                                  ? 10
                                                                  : 12,
                                                                ),
                                                                SizedBox(
                                                                  width:
                                                                      size.width <
                                                                          400
                                                                      ? 2
                                                                      : 3,
                                                                ),
                                                                Text(
                                                                  (book['averageRating']
                                                                              as num?)
                                                                          ?.toStringAsFixed(
                                                                            1,
                                                                          ) ??
                                                                      '0.0',
                                                                  style: GoogleFonts.poppins(
                                                                    color: Colors
                                                                        .white,
                                                                    fontSize:
                                                                        isTablet
                                                                        ? 10
                                                                        : 8,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      // Gradient Overlay
                                                      Positioned(
                                                        bottom: 0,
                                                        left: 0,
                                                        right: 0,
                                                        child: Container(
                                                          height: size.width < 400
                                                              ? 30
                                                              : 40,
                                                          decoration: BoxDecoration(
                                                            gradient: LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: [
                                                                Colors
                                                                    .transparent,
                                                                Colors.black
                                                                    .withOpacity(
                                                                  0.3,
                                                                ),
                                                              ],
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.only(
                                                              bottomLeft:
                                                                  Radius.circular(
                                                                size.width < 400
                                                                    ? 8
                                                                    : 12,
                                                              ),
                                                              bottomRight:
                                                                  Radius.circular(
                                                                size.width < 400
                                                                    ? 8
                                                                    : 12,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // Enhanced Book Info
                                              Expanded(
                                                flex: 1,
                                                child: Padding(
                                                  padding: EdgeInsets.fromLTRB(
                                                    size.width < 400 ? 8 : 12,
                                                    size.width < 400 ? 4 : 6,
                                                    size.width < 400 ? 8 : 12,
                                                    size.width < 400 ? 8 : 12,
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.center,
                                                    children: [
                                                      // Title
                                                      Text(
                                                        book['title'] ??
                                                            'Unknown Title',
                                                        style: GoogleFonts.inter(
                                                          color: Colors.white,
                                                          fontSize: size.width <
                                                              350
                                                              ? 10
                                                              : size.width < 400
                                                              ? 11
                                                              : isTablet
                                                              ? 15
                                                              : 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          height: 1.2,
                                                        ),
                                                        maxLines: 2,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                      ),
                                                      SizedBox(
                                                        height: size.width < 400
                                                            ? 4
                                                            : 6,
                                                      ),
                                                      // Author
                                                      Row(
                                                        children: [
                                                          Icon(
                                                            Icons.person_outline,
                                                            size: size.width < 400
                                                                ? 10
                                                                : 12,
                                                            color: Colors.blue
                                                                .withOpacity(0.7),
                                                          ),
                                                          SizedBox(
                                                            width: size.width <
                                                                400
                                                                ? 2
                                                                : 4,
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              book['author'] ??
                                                                  'Unknown Author',
                                                              style: GoogleFonts.poppins(
                                                                color: Colors
                                                                    .white70,
                                                                fontSize: size
                                                                        .width <
                                                                    350
                                                                ? 8
                                                                : size.width <
                                                                    400
                                                                ? 9
                                                                : isTablet
                                                                ? 12
                                                                : 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w400,
                                                              ),
                                                              maxLines: 1,
                                                              overflow: TextOverflow
                                                                  .ellipsis,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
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
              // Already on home
              break;
            case 1: // Wishlist
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WishlistPage()),
              );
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
                MaterialPageRoute(builder: (_) => UserProfilePage()),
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
  }
}
