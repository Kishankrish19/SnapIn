import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:snapin/splash_screen.dart';
import 'package:snapin/camera_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:snapin/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const MaterialApp(
    home: SplashScreen(),
    debugShowCheckedModeBanner: false,
  ));
}

class SnapInLoginScreen extends StatefulWidget {
  const SnapInLoginScreen({super.key});

  @override
  State<SnapInLoginScreen> createState() => _SnapInLoginScreenState();
}

class _SnapInLoginScreenState extends State<SnapInLoginScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: [drive.DriveApi.driveAppdataScope]);

  Future<void> _handleSignIn() async {
    try {
      final user = await _googleSignIn.signIn();
      if (user != null && mounted) {
        // Success -> Go to Camera
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => CameraScreen(
            onSignOut: () async {
              await _googleSignIn.disconnect();
              if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SnapInLoginScreen()));
            }, 
            user: user
          )),
        );
      }
    } catch (error) {
      print("Login error: $error");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 100, color: Colors.white),
            const SizedBox(height: 30),
            const Text("SNAPIN SECURE", style: TextStyle(color: Colors.white, fontFamily: "Courier", fontSize: 20)),
            const SizedBox(height: 50),
            ElevatedButton.icon(
              icon: const Icon(Icons.login),
              label: const Text("Authenticate with Google"),
              onPressed: _handleSignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white, 
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)
              ),
            ),
          ],
        ),
      ),
    );
  }
}