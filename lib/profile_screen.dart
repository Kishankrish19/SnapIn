import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:snapin/supabase_service.dart';

class ProfileScreen extends StatefulWidget {
  final GoogleSignInAccount user;
  final VoidCallback onSignOut;

  const ProfileScreen({super.key, required this.user, required this.onSignOut});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _usernameController = TextEditingController();
  DateTime? _dob;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.user.displayName ?? "Agent";
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    final profile = await _supabaseService.getUserProfile(widget.user.email);
    if (profile != null && mounted) {
      setState(() {
        _usernameController.text = profile['username'] ?? widget.user.displayName;
        // If you added 'dob' to supabase, load it here
      });
    }
  }

  Future<void> _saveProfile() async {
    await _supabaseService.updateProfile(
      widget.user.email,
      username: _usernameController.text,
    );
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Identity Updated")));
  }

  void _pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(primary: Colors.white, onPrimary: Colors.black, surface: Colors.grey),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _dob = picked);
  }

  void _showDeleteConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.red)),
        title: const Text("TERMINATE PROTOCOL?", style: TextStyle(color: Colors.red, fontFamily: "Courier", fontWeight: FontWeight.bold)),
        content: const Text("This action cannot be undone.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("CANCEL", style: TextStyle(color: Colors.white))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Close dialog
              await _supabaseService.deleteAccount(widget.user.email);
              widget.onSignOut(); // Log out
            },
            child: const Text("DELETE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showQRCode() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(30),
        height: 400,
        child: Column(
          children: [
            const Text("SCAN TO CONNECT", style: TextStyle(color: Colors.white, fontFamily: "Courier", fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: QrImageView(
                data: widget.user.email,
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text("IDENTITY", style: TextStyle(color: Colors.white, fontFamily: "Courier", letterSpacing: 3)),
        centerTitle: true,
        actions: [
          if (_isEditing)
            IconButton(icon: const Icon(Icons.check, color: Colors.green), onPressed: _saveProfile)
          else
            IconButton(icon: const Icon(Icons.edit, color: Colors.white), onPressed: () => setState(() => _isEditing = true)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Image Upload Coming Soon!"))),
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.grey[900],
                backgroundImage: widget.user.photoUrl != null ? NetworkImage(widget.user.photoUrl!) : null,
                child: widget.user.photoUrl == null ? const Icon(Icons.camera_alt, color: Colors.white54, size: 40) : null,
              ),
            ),
            const SizedBox(height: 30),

            // Editable Username
            Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white12)),
              child: Row(
                children: [
                  const Icon(Icons.person, color: Colors.white54),
                  const SizedBox(width: 20),
                  Expanded(
                    child: TextField(
                      controller: _usernameController,
                      enabled: _isEditing,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: "Courier", fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: "CODENAME",
                        labelStyle: TextStyle(color: Colors.grey, fontSize: 10, fontFamily: "Courier"),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Read-Only Email
            _buildInfoTile("FREQUENCY", widget.user.email, Icons.email),
            
            GestureDetector(
              onTap: _isEditing ? _pickDate : null,
              child: _buildInfoTile("ORIGIN DATE", _dob == null ? "Set Date of Birth" : "${_dob!.day}/${_dob!.month}/${_dob!.year}", Icons.cake),
            ),

            const SizedBox(height: 40),
            _buildActionTile("SHARE IDENTITY (QR)", Icons.qr_code, _showQRCode),
            const Divider(color: Colors.white24, height: 40),
            _buildActionTile("DISCONNECT (LOGOUT)", Icons.logout, widget.onSignOut, color: Colors.orange),
            _buildActionTile("SELF DESTRUCT (DELETE)", Icons.delete_forever, _showDeleteConfirm, color: Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white12)),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontFamily: "Courier")),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: "Courier", fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(String title, IconData icon, VoidCallback onTap, {Color color = Colors.white}) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.1)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(color: color, fontFamily: "Courier", fontWeight: FontWeight.bold)),
      trailing: Icon(Icons.arrow_forward_ios, color: color.withOpacity(0.5), size: 14),
    );
  }
}