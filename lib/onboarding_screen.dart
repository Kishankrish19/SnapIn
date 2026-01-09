import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snapin/supabase_service.dart';
import 'package:snapin/camera_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final GoogleSignInAccount googleUser;

  const OnboardingScreen({super.key, required this.googleUser});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  final _supabaseService = SupabaseService();
  bool _isLoading = false;

  Future<void> _completeRegistration() async {
    if (_phoneController.text.isEmpty || _usernameController.text.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await _supabaseService.createProfile(
        email: widget.googleUser.email,
        phone: _phoneController.text,
        username: _usernameController.text,
      );

      if (!mounted) return;
      // Success! Go to Camera
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CameraScreen(
          onSignOut: () {}, // Pass dummy or real function
          user: widget.googleUser
        )),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("IDENTIFY YOURSELF", style: TextStyle(fontFamily: "Courier", color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text("To connect with other agents.", style: TextStyle(fontFamily: "Courier", color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 50),
            
            // Username Field
            TextField(
              controller: _usernameController,
              style: const TextStyle(color: Colors.white, fontFamily: "Courier"),
              decoration: const InputDecoration(
                labelText: "CODENAME (USERNAME)",
                labelStyle: TextStyle(color: Colors.white54, fontFamily: "Courier"),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),

            // Phone Field
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white, fontFamily: "Courier"),
              decoration: const InputDecoration(
                labelText: "SIGNAL FREQUENCY (PHONE)",
                labelStyle: TextStyle(color: Colors.white54, fontFamily: "Courier"),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 50),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _completeRegistration,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.black) 
                  : const Text("INITIALIZE LINK", style: TextStyle(fontFamily: "Courier", fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}