import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snapin/camera_screen.dart';
import 'package:snapin/main.dart'; // To access SnapInLoginScreen
import 'package:snapin/supabase_service.dart';
import 'package:snapin/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: [
    'https://www.googleapis.com/auth/drive.appdata'
  ]);

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    // Artificial delay for branding
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // 1. Check Google Auth
    final googleUser = await _googleSignIn.signInSilently();

    if (googleUser != null) {
      // 2. Check Supabase Profile
      final profile = await SupabaseService().getUserProfile(googleUser.email);
      
      if (!mounted) return;

      if (profile != null) {
        // User exists -> Go to Camera
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => CameraScreen(
            onSignOut: () async {
              await _googleSignIn.disconnect();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context, 
                  MaterialPageRoute(builder: (_) => const SnapInLoginScreen()),
                  (route) => false // Remove all previous routes
                );
              }
            }, 
            user: googleUser
          )),
        );
      } else {
        // User is new -> Go to Onboarding
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => OnboardingScreen(googleUser: googleUser)),
        );
      }
    } else {
      // Not logged in -> Go to Login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const SnapInLoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Detect System Theme
    var brightness = MediaQuery.of(context).platformBrightness;
    bool isDarkMode = brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // DYNAMIC LOGO SWITCHER
            Image.asset(
              isDarkMode ? 'assets/logo_dark.png' : 'assets/logo_light.png',
              width: 150,
              height: 150,
              // If image fails, fallback to Icon
              errorBuilder: (context, error, stackTrace) {
                print("Error loading image: $error"); // DEBUG PRINT
                return Icon(Icons.camera, size: 100, color: isDarkMode ? Colors.white : Colors.black);
              },
            ),
            const SizedBox(height: 20),
            Text(
              "SNAPIN",
              style: TextStyle(
                fontFamily: "Courier", 
                fontSize: 24, 
                fontWeight: FontWeight.bold, 
                color: isDarkMode ? Colors.white : Colors.black,
                letterSpacing: 5
              ),
            ),
            const SizedBox(height: 50),
            CircularProgressIndicator(color: isDarkMode ? Colors.white : Colors.black),
          ],
        ),
      ),
    );
  }
}