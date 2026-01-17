import 'package:bookapp/UserArea/BookDetailsPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CategoryBooksPage extends StatefulWidget {
  final String categoryName;
  
  const CategoryBooksPage({Key? key, required this.categoryName}) : super(key: key);

  @override
  _CategoryBooksPageState createState() => _CategoryBooksPageState();
}

class _CategoryBooksPageState extends State<CategoryBooksPage> {
  String _selectedSort = 'title';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.shade900.withOpacity(0.3),
                Colors.purple.shade800.withOpacity(0.3),
              ],
            ),
          ),
        ),
        title: Text(
          widget.categoryName,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: isTablet ? 24 : 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0F0F), Color(0xFF0F0F0F), Color(0xFF0F0F0F)],
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: AppBar().preferredSize.height + MediaQuery.of(context).padding.top,
            ),
            // Sort controls
            Padding(
              padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.sort, color: Colors.white70, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedSort,
                        dropdownColor: const Color(0xFF1A1A1A),
                        icon: Icon(Icons.expand_more, color: Colors.white70, size: 20),
                        underline: const SizedBox(),
                        isExpanded: true,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                        items: [
                          DropdownMenuItem(
                            value: 'title',
                            child: Row(
                              children: [
                                Icon(Icons.sort_by_alpha, size: 16, color: Colors.white70),
                                const SizedBox(width: 8),
                                Text('Title'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'averageRating',
                            child: Row(
                              children: [
                                Icon(Icons.star, size: 16, color: Colors.white70),
                                const SizedBox(width: 8),
                                Text('Rating'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'createdDate',
                            child: Row(
                              children: [
                                Icon(Icons.access_time, size: 16, color: Colors.white70),
                                const SizedBox(width: 8),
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
                  ],
                ),
              ),
            ),
            // Books grid
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Books')
                    .where('genre', isEqualTo: widget.categoryName)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: Colors.blue),
                    );
                  }
                  
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading books',
                        style: GoogleFonts.poppins(color: Colors.red, fontSize: 16),
                      ),
                    );
                  }
                  
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.library_books, color: Colors.white38, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            'No books found in ${widget.categoryName}',
                            style: GoogleFonts.inter(
                              color: Colors.white70,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Check back later for new arrivals',
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  var books = snapshot.data!.docs;
                  
                  // Sort books
                  books.sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>? ?? {};
                    final bData = b.data() as Map<String, dynamic>? ?? {};

                    switch (_selectedSort) {
                      case 'title':
                        final aTitle = aData['title']?.toString() ?? '';
                        final bTitle = bData['title']?.toString() ?? '';
                        return aTitle.toLowerCase().compareTo(bTitle.toLowerCase());
                        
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
                        if (aDate is Timestamp && bDate is Timestamp) {
                          return bDate.compareTo(aDate);
                        } else if (aDate is String && bDate is String) {
                          return bDate.compareTo(aDate);
                        }
                        return 0;
                        
                      default:
                        return 0;
                    }
                  });

                  // Grid parameters
                  int crossAxisCount;
                  double childAspectRatio;
                  
                  if (size.width >= 1200) {
                    crossAxisCount = 4;
                    childAspectRatio = 0.68;
                  } else if (size.width >= 900) {
                    crossAxisCount = 3;
                    childAspectRatio = 0.65;
                  } else if (size.width >= 600) {
                    crossAxisCount = 3;
                    childAspectRatio = 0.61;
                  } else if (size.width >= 400) {
                    crossAxisCount = 2;
                    childAspectRatio = 0.58;
                  } else {
                    crossAxisCount = 2;
                    childAspectRatio = 0.55;
                  }

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
                    child: GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: isTablet ? 20 : 14,
                        mainAxisSpacing: isTablet ? 24 : 18,
                        childAspectRatio: childAspectRatio,
                      ),
                      itemCount: books.length,
                      itemBuilder: (context, index) {
                        final book = books[index].data() as Map<String, dynamic>? ?? {};
                        final hasRating = book['averageRating'] != null && book['averageRating'] is num;

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BookDetailsPage(book: book),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(size.width < 400 ? 12 : 16),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: size.width < 400 ? 15 : 20,
                                  offset: Offset(0, size.width < 400 ? 6 : 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Book Cover
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    margin: EdgeInsets.all(size.width < 400 ? 8 : 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(size.width < 400 ? 8 : 12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.4),
                                          blurRadius: size.width < 400 ? 8 : 12,
                                          offset: Offset(0, size.width < 400 ? 4 : 6),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(size.width < 400 ? 8 : 12),
                                          child: Image.network(
                                            book['coverImage'] ?? 'https://via.placeholder.com/300',
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: [
                                                      Colors.grey.shade800,
                                                      Colors.grey.shade900,
                                                    ],
                                                  ),
                                                ),
                                                child: Center(
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(
                                                        Icons.menu_book,
                                                        color: Colors.white54,
                                                        size: size.width < 400 ? 24 : isTablet ? 40 : 32,
                                                      ),
                                                      SizedBox(height: size.width < 400 ? 4 : 8),
                                                      Text(
                                                        'Book Cover',
                                                        style: GoogleFonts.poppins(
                                                          color: Colors.white38,
                                                          fontSize: size.width < 400 ? 8 : isTablet ? 12 : 10,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        // Rating Badge
                                        if (hasRating)
                                          Positioned(
                                            top: size.width < 400 ? 4 : 8,
                                            right: size.width < 400 ? 4 : 8,
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: size.width < 400 ? 6 : 8,
                                                vertical: size.width < 400 ? 2 : 4,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Colors.black.withOpacity(0.8),
                                                    Colors.black.withOpacity(0.6),
                                                  ],
                                                ),
                                                borderRadius: BorderRadius.circular(size.width < 400 ? 8 : 12),
                                                border: Border.all(color: Colors.amber.withOpacity(0.3)),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.star,
                                                    color: Colors.amber,
                                                    size: size.width < 400 ? 10 : 12,
                                                  ),
                                                  SizedBox(width: size.width < 400 ? 2 : 3),
                                                  Text(
                                                    book['averageRating'].toStringAsFixed(1),
                                                    style: GoogleFonts.poppins(
                                                      color: Colors.white,
                                                      fontSize: size.width < 400 ? 8 : 10,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Book Info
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
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        // Title
                                        Text(
                                          book['title'] ?? 'Unknown Title',
                                          style: GoogleFonts.inter(
                                            color: Colors.white,
                                            fontSize: size.width < 350 ? 10 : size.width < 400 ? 11 : isTablet ? 15 : 13,
                                            fontWeight: FontWeight.w600,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: size.width < 400 ? 4 : 6),
                                        // Author
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.person_outline,
                                              size: size.width < 400 ? 10 : 12,
                                              color: Colors.blue.withOpacity(0.7),
                                            ),
                                            SizedBox(width: size.width < 400 ? 2 : 4),
                                            Expanded(
                                              child: Text(
                                                book['author'] ?? 'Unknown Author',
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white70,
                                                  fontSize: size.width < 350 ? 8 : size.width < 400 ? 9 : isTablet ? 12 : 10,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}