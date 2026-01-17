import 'dart:math';

import 'package:bookapp/AdminArea/AddBook.dart';
import 'package:bookapp/AdminArea/AdminDashboardPage.dart';
import 'package:bookapp/AdminArea/AdminOrderManagementPage.dart';
import 'package:bookapp/AdminArea/MainCategory.dart';
import 'package:bookapp/AdminArea/ShowContact.dart';
import 'package:bookapp/AdminArea/ShowReviews.dart';
import 'package:bookapp/Authentication/AdminRegisterPage.dart';
import 'package:bookapp/Authentication/LoginPage.dart';
import 'package:bookapp/Authentication/UserRegisterPage.dart';
import 'package:bookapp/Authentication/addrole.dart';
import 'package:bookapp/UserArea/ContactPage.dart';
import 'package:bookapp/UserArea/OrderConfirmationPage.dart';
import 'package:bookapp/UserArea/OrderHistoryPage.dart';
import 'package:bookapp/UserArea/UserProfilePage.dart';
import 'package:bookapp/UserArea/home.dart';
import 'package:bookapp/screen/SplashScreen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';



void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});


  @override
  Widget build(BuildContext context) {
   return MaterialApp(
    title: 'BookStore',
    debugShowCheckedModeBanner: false,
    home:  SplashScreen(),
   );
  }
}


 