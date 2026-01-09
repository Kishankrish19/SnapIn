import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:snapin/preview_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snapin/memories_screen.dart';
import 'package:snapin/friends_screen.dart';
import 'package:snapin/profile_screen.dart';
import 'package:snapin/inbox_screen.dart';


class CameraScreen extends StatefulWidget {
  final VoidCallback onSignOut;
  final GoogleSignInAccount user;

  const CameraScreen({super.key, required this.onSignOut, required this.user});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  
  // Camera State
  double _currentZoom = 1.0;
  double _maxZoom = 1.0;
  FlashMode _flashMode = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    await Permission.camera.request();
    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;
    _startCamera(_selectedCameraIndex);
  }

  void _startCamera(int index) async {
    final camera = _cameras[index];
    _controller = CameraController(
      camera,
      ResolutionPreset.high, // 'high' is faster/smoother than 'ultraHigh' for previews
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      // Get Zoom capabilities
      _maxZoom = await _controller!.getMaxZoomLevel();
      
      if (mounted) setState(() => _isCameraInitialized = true);
    } catch (e) {
      print("Camera Error: $e");
    }
  }

  void _switchCamera() {
    if (_cameras.length < 2) return;
    setState(() {
      _isCameraInitialized = false;
      _selectedCameraIndex = (_selectedCameraIndex == 0) ? 1 : 0;
      _currentZoom = 1.0; // Reset zoom on switch
    });
    _startCamera(_selectedCameraIndex);
  }

  void _toggleFlash() {
    if (_controller == null) return;
    // Cycle: Off -> Auto -> Torch -> Off
    FlashMode newMode;
    if (_flashMode == FlashMode.off) {
      newMode = FlashMode.auto;
    } else if (_flashMode == FlashMode.auto) {
      newMode = FlashMode.torch;
    } else {
      newMode = FlashMode.off;
    }

    _controller!.setFlashMode(newMode);
    setState(() => _flashMode = newMode);
  }

  Future<void> _takePicture() async {
    if (!_controller!.value.isInitialized || _controller!.value.isTakingPicture) return;
    try {
      // If flash is Auto, we might need a delay, but CameraX handles it mostly
      XFile file = await _controller!.takePicture();
      if (!mounted) return;
      
      // Turn off torch if it was on
      if (_flashMode == FlashMode.torch) {
        _controller!.setFlashMode(FlashMode.off);
        setState(() => _flashMode = FlashMode.off);
      }

      Navigator.push(context, MaterialPageRoute(builder: (context) => 
          PreviewScreen(imagePath: file.path, user: widget.user)
      ));
    } catch (e) { print(e); }
  }

  // --- GESTURE HANDLERS ---
  void _onScaleStart(ScaleStartDetails details) {
    _currentZoom = 1.0; 
    // We don't reset logic here usually, just prepare for updates
  }

  void _onScaleUpdate(ScaleUpdateDetails details) async {
    if (_controller == null) return;
    // Simple zoom calculation
    double scale = _currentZoom * details.scale;
    if (scale < 1.0) scale = 1.0;
    if (scale > _maxZoom) scale = _maxZoom;
    await _controller!.setZoomLevel(scale);
  }

  void _onTapFocus(TapUpDetails details, BoxConstraints constraints) {
    if (_controller == null || !_isCameraInitialized) return;
    
    // Calculate relative position (0.0 to 1.0)
    final offset = Offset(
      details.localPosition.dx / constraints.maxWidth,
      details.localPosition.dy / constraints.maxHeight,
    );
    _controller!.setFocusPoint(offset);
    _controller!.setExposurePoint(offset);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized || _controller == null) {
      return const Scaffold(backgroundColor: Colors.black, body: Center(child: CircularProgressIndicator(color: Colors.white)));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Camera Feed with Gestures (Zoom/Focus)
              GestureDetector(
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onTapUp: (details) => _onTapFocus(details, constraints),
                child: CameraPreview(_controller!),
              ),

              // 2. Top Bar
              Positioned(
                top: 50, left: 20, right: 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ProfileScreen(user: widget.user, onSignOut: widget.onSignOut))),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.black54,
                        backgroundImage: widget.user.photoUrl != null ? NetworkImage(widget.user.photoUrl!) : null,
                        child: widget.user.photoUrl == null ? const Icon(Icons.person, color: Colors.white) : null,
                      ),
                    ),
                    const Text("SNAPIN", style: TextStyle(color: Colors.white, fontFamily: "Courier", fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2)),
                    
                    // Flash Toggle
                    GestureDetector(
                      onTap: _toggleFlash,
                      child: CircleAvatar(
                        backgroundColor: _flashMode == FlashMode.off ? Colors.black54 : Colors.white,
                        child: Icon(
                          _flashMode == FlashMode.auto ? Icons.flash_auto : 
                          _flashMode == FlashMode.torch ? Icons.flash_on : Icons.flash_off, 
                          color: _flashMode == FlashMode.off ? Colors.white : Colors.black
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Right Sidebar
              Positioned(
                top: 120, right: 20,
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _switchCamera,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 28),
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FriendsScreen())),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.group_add, color: Colors.white, size: 28),
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Capture Button
              Positioned(
                bottom: 60, left: 0, right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: _takePicture,
                    child: Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                      child: Center(
                        child: Container(
                          width: 70, height: 70,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.2)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 5. Vault Button
              Positioned(
                bottom: 80, left: 40, 
                child: GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => MemoriesScreen(user: widget.user))),
                  child: const Column(
                    children: [
                       Icon(Icons.photo_library, color: Colors.white, size: 30),
                       SizedBox(height: 5),
                       Text("Vault", style: TextStyle(color: Colors.white, fontSize: 10, fontFamily: "Courier")),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 80, right: 40, 
                child: GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => InboxScreen(user: widget.user))),
                  child: const Column(
                    children: [
                       Icon(Icons.chat_bubble_outline, color: Colors.white, size: 30),
                       SizedBox(height: 5),
                       Text("Chat", style: TextStyle(color: Colors.white, fontSize: 10, fontFamily: "Courier")),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
      ),
    );
  }
}