import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/UserArea/OrderConfirmationPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

// Constants for Firestore collections and delivery charges
class FirestoreCollections {
  static const String users = 'Users';
  static const String books = 'Books';
  static const String orders = 'Orders';
  static const String cart = 'Cart';
}

class DeliveryCharges {
  static const double cod = 150.0;
  static const double online = 100.0;
}

enum PaymentMethod { cod, bankTransfer, accountTransfer }

class CheckoutPage extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double totalAmount;
  final int totalItems;

  const CheckoutPage({
    Key? key,
    required this.cartItems,
    required this.totalAmount,
    required this.totalItems,
  }) : super(key: key);

  @override
  _CheckoutPageState createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _transactionIdController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountTitleController = TextEditingController();

  bool _isLoading = false;
  bool _isUserDataLoading = false;
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cod;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _bankNameController.dispose();
    _accountHolderController.dispose();
    _transactionIdController.dispose();
    _accountNumberController.dispose();
    _accountTitleController.dispose();
    super.dispose();
  }

  double get deliveryCharge {
    return _selectedPaymentMethod == PaymentMethod.cod
        ? DeliveryCharges.cod
        : DeliveryCharges.online;
  }

  double get finalTotal {
    return widget.totalAmount + deliveryCharge;
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isUserDataLoading = true;
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isUserDataLoading = false;
      });
      return;
    }
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection(FirestoreCollections.users)
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        _nameController.text = data['name'] ?? '';
      }
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUserDataLoading = false;
        });
      }
    }
  }

  String _getPaymentMethodString() {
    switch (_selectedPaymentMethod) {
      case PaymentMethod.cod:
        return 'Cash on Delivery (COD)';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.accountTransfer:
        return 'Account Transfer';
    }
  }

  // Reusable validation for text fields (alphabets and spaces)
  String? validateTextField(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final text = value.trim();
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(text)) {
      return '$fieldName should contain only alphabets and spaces';
    }
    if (text.length < 3 || text.length > 30) {
      return '$fieldName must be 3-30 characters';
    }
    return null;
  }

  // Updated validation for transaction ID (exactly 9 digits)
  String? validateTransactionId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Transaction ID is required';
    }
    final transactionId = value.trim();
    if (!RegExp(r'^\d+$').hasMatch(transactionId)) {
      return 'Transaction ID must contain only digits';
    }
    if (transactionId.length < 9) {
      return 'Transaction ID must be exactly 9 digits';
    }
    if (transactionId.length > 9) {
      return 'Transaction ID must be exactly 9 digits';
    }
    return null;
  }

  // Updated validation for account number (exactly 16 digits)
  String? validateAccountNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Account number is required';
    }
    final accountNumber = value.trim();
    if (!RegExp(r'^\d+$').hasMatch(accountNumber)) {
      return 'Account number must contain only digits';
    }
    if (accountNumber.length < 16) {
      return 'Account number must be exactly 16 digits';
    }
    if (accountNumber.length > 16) {
      return 'Account number must be exactly 16 digits';
    }
    return null;
  }

  // Basic input sanitization
  String sanitizeInput(String input) {
    return input.replaceAll(RegExp(r'[<>]'), '');
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedPaymentMethod == PaymentMethod.bankTransfer &&
        (_bankNameController.text.trim().isEmpty ||
            _accountHolderController.text.trim().isEmpty ||
            _transactionIdController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all bank transfer details'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedPaymentMethod == PaymentMethod.accountTransfer &&
        (_accountNumberController.text.trim().isEmpty ||
            _accountTitleController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all account transfer details'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
      return;
    }

    try {
      final orderRef = FirebaseFirestore.instance.collection(FirestoreCollections.orders).doc();
      final orderData = {
        'orderId': orderRef.id,
        'userId': user.uid,
        'userName': sanitizeInput(_nameController.text.trim()),
        'userPhone': sanitizeInput(_phoneController.text.trim()),
        'userAddress': sanitizeInput(_addressController.text.trim()),
        'items': widget.cartItems.map((item) => {
              'bookId': item['bookId'],
              'title': item['title'],
              'author': item['author'],
              'price': item['price'],
              'quantity': item['quantity'],
              'coverImage': item['coverImage'],
            }).toList(),
        'totalAmount': widget.totalAmount,
        'deliveryCharge': deliveryCharge,
        'finalTotal': finalTotal,
        'totalItems': widget.totalItems,
        'paymentMethod': _getPaymentMethodString(),
        'paymentDetails': _selectedPaymentMethod == PaymentMethod.bankTransfer
            ? {
                'bankName': sanitizeInput(_bankNameController.text.trim()),
                'accountHolder': sanitizeInput(_accountHolderController.text.trim()),
                'transactionId': sanitizeInput(_transactionIdController.text.trim()),
              }
            : _selectedPaymentMethod == PaymentMethod.accountTransfer
                ? {
                    'accountNumber': sanitizeInput(_accountNumberController.text.trim()),
                    'accountTitle': sanitizeInput(_accountTitleController.text.trim()),
                  }
                : {},
        'status': _selectedPaymentMethod == PaymentMethod.cod
            ? 'Pending'
            : 'Payment Verification Pending',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        for (var item in widget.cartItems) {
          final bookId = item['bookId'] as String;
          final quantity = item['quantity'] as int;
          final bookRef = FirebaseFirestore.instance.collection(FirestoreCollections.books).doc(bookId);

          final bookSnapshot = await transaction.get(bookRef);
          if (!bookSnapshot.exists) {
            throw Exception('Book $bookId not found');
          }

          final currentStock = bookSnapshot.data()!['stockQuantity'] as int;
          if (currentStock < quantity) {
            throw Exception('Insufficient stock for ${item['title']}');
          }

          transaction.update(bookRef, {
            'stockQuantity': FieldValue.increment(-quantity),
          });
        }

        transaction.set(orderRef, orderData);

        final cartCollection = FirebaseFirestore.instance
            .collection(FirestoreCollections.users)
            .doc(user.uid)
            .collection(FirestoreCollections.cart);
        for (var item in widget.cartItems) {
          final bookId = item['bookId'] as String;
          transaction.delete(cartCollection.doc(bookId));
        }
      });

      final savedOrder = await orderRef.get();
      final updatedOrderData = savedOrder.data() as Map<String, dynamic>;
      updatedOrderData['orderId'] = orderRef.id;

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationPage(orderData: updatedOrderData),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      String errorMessage;
      if (e.toString().contains('Book') && e.toString().contains('not found')) {
        errorMessage = 'One or more items are no longer available.';
      } else if (e.toString().contains('Insufficient stock')) {
        errorMessage = e.toString().split('Exception: ')[1];
      } else if (e is FirebaseException && e.code == 'unavailable') {
        errorMessage = 'No internet connection. Please check your network and try again.';
      } else {
        errorMessage = 'An error occurred while placing your order. Please try again.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      print('Error placing order: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildPaymentMethodCard(PaymentMethod method, String title, String subtitle, IconData icon) {
    final isSelected = _selectedPaymentMethod == method;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.white.withOpacity(0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue : Colors.white70,
              size: 24,
              semanticLabel: title,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: isSelected ? Colors.blue : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Colors.blue,
                size: 20,
                semanticLabel: 'Selected',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentDetailsForm() {
    if (_selectedPaymentMethod == PaymentMethod.cod) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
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
            '${_getPaymentMethodString()} Details',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          if (_selectedPaymentMethod == PaymentMethod.bankTransfer) ...[
            TextFormField(
              controller: _bankNameController,
              decoration: InputDecoration(
                labelText: 'Bank Name',
                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              style: GoogleFonts.poppins(color: Colors.white),
              validator: (value) => validateTextField(value, 'Bank name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accountHolderController,
              decoration: InputDecoration(
                labelText: 'Account Holder Name',
                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              style: GoogleFonts.poppins(color: Colors.white),
              validator: (value) => validateTextField(value, 'Account holder name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _transactionIdController,
              decoration: InputDecoration(
                labelText: 'Transaction ID (exactly 9 digits)',
                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText: 'Enter exactly 9 digits',
                helperStyle: GoogleFonts.poppins(color: Colors.white54, fontSize: 11),
              ),
              style: GoogleFonts.poppins(color: Colors.white),
              keyboardType: TextInputType.number,
              maxLength: 9,
              validator: validateTransactionId,
            ),
          ],
          if (_selectedPaymentMethod == PaymentMethod.accountTransfer) ...[
            TextFormField(
              controller: _accountNumberController,
              decoration: InputDecoration(
                labelText: 'Account Number (exactly 16 digits)',
                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText: 'Enter exactly 16 digits',
                helperStyle: GoogleFonts.poppins(color: Colors.white54, fontSize: 11),
              ),
              style: GoogleFonts.poppins(color: Colors.white),
              keyboardType: TextInputType.number,
              maxLength: 16,
              validator: validateAccountNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accountTitleController,
              decoration: InputDecoration(
                labelText: 'Account Name/Title',
                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              style: GoogleFonts.poppins(color: Colors.white),
              validator: (value) => validateTextField(value, 'Account name'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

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
              onPressed: () => Navigator.pop(context),
              tooltip: 'Go back',
            ),
            title: Text(
              'Checkout',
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
        child: _isUserDataLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.all(isTablet ? 24 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: (isTablet ? 90 : 80) + MediaQuery.of(context).padding.top + 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Form(
                        key: _formKey,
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
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: 'Full Name',
                                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              style: GoogleFonts.poppins(color: Colors.white),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Full name is required';
                                }
                                final name = value.trim();
                                if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name)) {
                                  return 'Name should contain only alphabets and spaces';
                                }
                                if (name.length < 2 || name.length > 50) {
                                  return 'Name must be 2-50 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phoneController,
                              decoration: InputDecoration(
                                labelText: 'Phone Number',
                                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              style: GoogleFonts.poppins(color: Colors.white),
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Phone number is required';
                                }
                                final phone = value.trim().replaceAll(RegExp(r'\s+|-'), '');
                                if (!RegExp(r'^\+?\d{10,15}$').hasMatch(phone)) {
                                  return 'Phone number must be 10-15 digits';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _addressController,
                              decoration: InputDecoration(
                                labelText: 'Shipping Address',
                                labelStyle: GoogleFonts.poppins(color: Colors.white70),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              style: GoogleFonts.poppins(color: Colors.white),
                              maxLines: 3,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Shipping address is required';
                                }
                                if (value.trim().length > 200) {
                                  return 'Address cannot exceed 200 characters';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Select Payment Method',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentMethodCard(
                      PaymentMethod.cod,
                      'Cash on Delivery (COD)',
                      'Pay when you receive your order (Rs ${DeliveryCharges.cod.toInt()} delivery charges)',
                      Icons.money,
                    ),
                    _buildPaymentMethodCard(
                      PaymentMethod.bankTransfer,
                      'Bank Transfer',
                      'Transfer money directly to bank account (Rs ${DeliveryCharges.online.toInt()} delivery charges)',
                      Icons.account_balance,
                    ),
                    _buildPaymentMethodCard(
                      PaymentMethod.accountTransfer,
                      'Account Transfer',
                      'Transfer using account details (Rs ${DeliveryCharges.online.toInt()} delivery charges)',
                      Icons.account_circle,
                    ),
                    _buildPaymentDetailsForm(),
                    const SizedBox(height: 24),
                    Text(
                      'Order Items',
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
                      itemCount: widget.cartItems.length,
                      itemBuilder: (context, index) {
                        final item = widget.cartItems[index];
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
                                    color: Colors.grey[300],
                                    child: const Icon(Icons.book, color: Colors.grey),
                                  ),
                                  errorWidget: (context, url, error) => const Icon(Icons.book),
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
                                    ),
                                    Text(
                                      item['author'] ?? 'Unknown',
                                      style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                                    ),
                                    Text(
                                      'Qty: ${item['quantity']}',
                                      style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                                    ),
                                    Text(
                                      'Rs ${(item['price'] * item['quantity']).toStringAsFixed(2)}',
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
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Items',
                                style: GoogleFonts.inter(color: Colors.white, fontSize: 16),
                              ),
                              Text(
                                '${widget.totalItems}',
                                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Subtotal',
                                style: GoogleFonts.inter(color: Colors.white, fontSize: 16),
                              ),
                              Text(
                                'Rs ${widget.totalAmount.toStringAsFixed(2)}',
                                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Delivery Charges',
                                style: GoogleFonts.inter(color: Colors.white, fontSize: 16),
                              ),
                              Text(
                                'Rs ${deliveryCharge.toStringAsFixed(2)}',
                                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white24, height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Final Total',
                                style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Rs ${finalTotal.toStringAsFixed(2)}',
                                style: GoogleFonts.inter(
                                  color: Colors.green.shade400,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: isTablet ? 56 : 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                'Place Order - ${_getPaymentMethodString()}',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: isTablet ? 16 : 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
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