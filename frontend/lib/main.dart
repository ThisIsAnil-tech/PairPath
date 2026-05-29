import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_service.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ApiService()),
      ],
      child: const PairPathApp(),
    ),
  );
}

class PairPathApp extends StatelessWidget {
  const PairPathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PairPath',
      debugShowCheckedModeBanner: false,
      
      // Elite curated warm light ivory and cream luxury theme
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFFC5A880), // Champagne Gold
        scaffoldBackgroundColor: const Color(0xFFFAF9F6), // Warm Ivory White
        
        colorScheme: const ColorScheme.light(
          primary: Color(0xFFC5A880),
          secondary: Color(0xFF8FA79B), // Soft Sage Green
          surface: Color(0xFFFFFFFF), // Pure White
          background: Color(0xFFFAF9F6),
          error: Color(0xFFDC2626),
        ),

        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Color(0xFFF4F1EA), // Soft Warm Cream
          centerTitle: true,
          iconTheme: IconThemeData(color: Color(0xFF2C2A29)), // Luxury deep charcoal
          titleTextStyle: TextStyle(
            color: Color(0xFF2C2A29),
            fontSize: 18.0,
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC5A880), // Luxury Champagne Gold
            foregroundColor: Colors.white,
            elevation: 1,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),

        fontFamily: 'Inter',
      ),
      
      home: const AppShell(),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final api = Provider.of<ApiService>(context);

    // Switch screen according to authentication status
    if (api.currentUser == null) {
      return const AuthScreen();
    } else {
      return const HomeScreen();
    }
  }
}

