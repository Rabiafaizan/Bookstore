import 'package:bookapp/UserArea/CartPage.dart';
import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/WishlistPage.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Constants for theming
const kNavBarHeight = 70.0;
const kNavBarMargin = EdgeInsets.fromLTRB(20, 0, 20, 20);
const kNavBarRadius = 16.0;
const kIconSize = 24.0;
const kAnimationDuration = Duration(milliseconds: 300);
const kBackgroundColor = Color(0xFF212121);
const kSelectedColor = Colors.white;
const kUnselectedColor = Colors.white70;

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<BottomNavItem> items;

  const CustomBottomNavigation({
    super.key, // Use non-nullable key with super
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: kNavBarHeight,
      margin: kNavBarMargin,
      decoration: BoxDecoration(
        color: kBackgroundColor,
        borderRadius: BorderRadius.circular(kNavBarRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: items.asMap().entries.map((entry) {
          int index = entry.key;
          BottomNavItem item = entry.value;
          return _buildNavItem(context, index, item);
        }).toList(),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, BottomNavItem item) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: kAnimationDuration,
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.2 : 1.0,
              duration: kAnimationDuration,
              curve: Curves.easeInOut,
              child: AnimatedSwitcher(
                duration: kAnimationDuration,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: child,
                  );
                },
                child: Icon(
                  isSelected ? item.activeIcon : item.icon,
                  key: ValueKey(isSelected),
                  color: isSelected ? kSelectedColor : kUnselectedColor,
                  size: kIconSize,
                ),
              ),
            ),
            AnimatedContainer(
              duration: kAnimationDuration,
              curve: Curves.easeInOut,
              margin: const EdgeInsets.only(top: 4),
              height: 3,
              width: isSelected ? 20 : 0,
              decoration: BoxDecoration(
                color: kSelectedColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class AppNavigationItems {
  static List<BottomNavItem> getMainNavItems() {
    return [
      BottomNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: 'Home',
      ),
      BottomNavItem(
        icon: Icons.favorite_outline,
        activeIcon: Icons.favorite,
        label: 'Wishlist',
      ),
      BottomNavItem(
        icon: Icons.shopping_cart_outlined,
        activeIcon: Icons.shopping_cart,
        label: 'Cart',
      ),
      BottomNavItem(
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Profile',
      ),
      BottomNavItem(
        icon: Icons.phone,
        activeIcon: Icons.phone,
        label: 'Contact',
      ),
    ];
  }
}

mixin NavigationHandler {
  void handleNavigation(
    BuildContext context,
    int index, {
    required String currentPage,
  }) {
    // Prevent navigation if already on the target page
    if ((currentPage == 'home' && index == 0) ||
        (currentPage == 'wishlist' && index == 1) ||
        (currentPage == 'cart' && index == 2) ||
        (currentPage == 'profile' && index == 3) ||
        (currentPage == 'contact' && index == 4)) {
      // Pop to the root if already on the target page
      if (Navigator.canPop(context)) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
      return;
    }

    Widget page;
    switch (index) {
      case 0:
        page = const Home();
        break;
      case 1:
        page = const WishlistPage();
        break;
      case 2:
        page = const CartPage();
        break;
      case 3:
        page = const UserProfilePage();
        break;
      case 4:
        page = const ContactPage();
        break;
      default:
        return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: kAnimationDuration,
      ),
    );
  }
}