import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_screen.dart';
import '../services/athlete_service.dart';
import '../models/athlete.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> with WidgetsBindingObserver {
  int _currentStep = 0;
  CameraController? _cameraController;
  XFile? _capturedPhoto;
  bool _isCameraReady = false;

  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController     = TextEditingController();
  final _ageController      = TextEditingController();
  final _heightController   = TextEditingController();
  final _weightController   = TextEditingController();
  final _phoneController    = TextEditingController();
  final _otpController      = TextEditingController();

  String _selectedGender   = 'Male';
  String _selectedState    = 'Haryana';
  String _selectedDistrict = 'Gurgaon';
  bool _isLoading       = false;
  bool _otpSent         = false;
  bool _phoneVerified   = false;

  static const int _totalSteps = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = _cameraController;
    if (cameraController == null || !cameraController.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  void _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;
    
    final frontCam = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      frontCam,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.jpeg : ImageFormatGroup.bgra8888,
    );
    
    _cameraController = controller;

    try {
      await controller.initialize();
      if (mounted) setState(() => _isCameraReady = true);
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // Phone "verification" — just validates format locally (no Supabase OTP call
  // to avoid conflicting phone-auth sessions with email signup).
  void _confirmPhone() {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      _showSnack('Enter a valid 10-digit phone number');
      return;
    }
    setState(() => _phoneVerified = true);
    _showSnack('Phone number saved ✅');
  }

  // ── Photo ─────────────────────────────────────────────────────────────────
  void _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      final photo = await _cameraController!.takePicture();
      setState(() => _capturedPhoto = photo);
    } catch (e) {
      debugPrint('Photo error: $e');
    }
  }

  // ── Step Navigation ────────────────────────────────────────────────────────
  void _onNext() {
    // Validate Account step
    if (_currentStep == 0) {
      if (_nameController.text.trim().isEmpty) {
        _showSnack('Please enter your full name');
        return;
      }
      if (!_emailController.text.contains('@')) {
        _showSnack('Please enter a valid email address');
        return;
      }
      if (_passwordController.text.length < 6) {
        _showSnack('Password must be at least 6 characters long');
        return;
      }
      if (_ageController.text.isEmpty) {
        _showSnack('Please enter your age');
        return;
      }
    }

    // Validate phone step
    if (_currentStep == 1 && !_phoneVerified) {
      _showSnack('Please verify your phone number first');
      return;
    }

    // Validate Photo step
    if (_currentStep == 2 && _capturedPhoto == null) {
      _showSnack('Please capture your face photo to continue');
      return;
    }

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _handleRegistration();
    }
  }

  // ── Registration ──────────────────────────────────────────────────────────
  void _handleRegistration() async {
    setState(() => _isLoading = true);
    try {
      var user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        final authResponse = await Supabase.instance.client.auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        user = authResponse.user;
      }

      if (user != null) {
        String? profileUrl;
        if (_capturedPhoto != null) {
          try {
            profileUrl = await AthleteService().uploadProfilePhoto(user.id, _capturedPhoto!.path);
          } catch (e) {
            debugPrint('Photo upload failed: $e');
          }
        }

        final athlete = Athlete(
          userId: user.id,
          name: _nameController.text.trim(),
          age: int.tryParse(_ageController.text) ?? 16,
          gender: _selectedGender,
          state: _selectedState,
          district: _selectedDistrict,
          height: double.tryParse(_heightController.text) ?? 170,
          weight: double.tryParse(_weightController.text) ?? 65,
          phone: _phoneController.text.trim(),
          profileImageUrl: profileUrl,
        );

        await AthleteService().saveProfile(athlete);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('socketexception') ||
          errorStr.contains('failed host lookup') ||
          errorStr.contains('network') ||
          errorStr.contains('no address associated')) {
        _showSnack(
          '📶 No internet connection.\n'
          'Registration requires internet to create your account.\n'
          'Please connect to WiFi or mobile data and try again.',
          isError: true,
          duration: const Duration(seconds: 6),
        );
      } else {
        _showSnack('Registration failed: $e', isError: true);
      }
    }
  }

  void _showSnack(String msg, {bool isError = false, Duration duration = const Duration(seconds: 3)}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: isError ? Colors.red.shade800 : const Color(0xFF1E2128),
        behavior: SnackBarBehavior.floating,
        duration: duration,
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F1115),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF39FF14))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      appBar: AppBar(
        title: Text(
          'ATHLETE REGISTRATION',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 15),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stepper(
        type: StepperType.vertical,
        currentStep: _currentStep,
        onStepContinue: _onNext,
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep--);
        },
        steps: [
          Step(
            title: const Text('ID'),
            isActive: _currentStep >= 0,
            content: _buildAccountStep(),
          ),
          Step(
            title: const Text('Phone'),
            isActive: _currentStep >= 1,
            content: _buildPhoneStep(),
          ),
          Step(
            title: const Text('Photo'),
            isActive: _currentStep >= 2,
            content: _buildPhotoStep(),
          ),
          Step(
            title: const Text('Body'),
            isActive: _currentStep >= 3,
            content: _buildPhysicalsStep(),
          ),
          Step(
            title: const Text('Location'),
            isActive: _currentStep >= 4,
            content: _buildLocationStep(),
          ),
        ],
        controlsBuilder: (context, details) {
          final isLast = _currentStep == _totalSteps - 1;
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF39FF14),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      isLast ? 'REGISTER' : 'NEXT',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                if (_currentStep > 0) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: details.onStepCancel,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('BACK', style: GoogleFonts.outfit(color: Colors.white)),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Steps ─────────────────────────────────────────────────────────────────
  Widget _buildAccountStep() {
    return Column(
      children: [
        _buildTextField(_nameController, 'Full Name', Icons.person_outline),
        const SizedBox(height: 14),
        _buildTextField(_emailController, 'Email Address', Icons.email_outlined),
        const SizedBox(height: 14),
        _buildTextField(_passwordController, 'Password', Icons.lock_outline, isPassword: true),
        const SizedBox(height: 14),
        _buildTextField(_ageController, 'Age', Icons.calendar_today_outlined, isNumeric: true),
        const SizedBox(height: 14),
        _buildGenderSelector(),
      ],
    );
  }

  Widget _buildPhoneStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phone Verification',
            style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter your 10-digit mobile number.',
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.white54),
          ),
          const SizedBox(height: 20),

          // Phone field
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('+91', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  enabled: !_phoneVerified,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    labelStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.phone_outlined, color: Color(0xFF39FF14)),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Confirm button
          if (!_phoneVerified)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _confirmPhone,
                icon: const Icon(Icons.check_circle_outline, color: Colors.black),
                label: Text('CONFIRM NUMBER',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF39FF14),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),

          // Verified badge
          if (_phoneVerified)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified, color: Colors.green, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '+91 ${_phoneController.text} confirmed ✅\nTap NEXT to continue.',
                      style: GoogleFonts.outfit(color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _phoneVerified = false;
                      _phoneController.clear();
                    }),
                    child: Text('Edit', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 12)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPhotoStep() {
    return Column(
      children: [
        Text('Face Enrollment',
            style: GoogleFonts.outfit(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        Text('Used to verify identity during tests.',
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.white60)),
        const SizedBox(height: 30),
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF39FF14), width: 3),
                ),
                child: ClipOval(
                  child: _capturedPhoto != null
                      ? Image.file(File(_capturedPhoto!.path), fit: BoxFit.cover)
                      : (_isCameraReady && _cameraController != null
                          ? Center(
                              child: AspectRatio(
                                aspectRatio: 1 / _cameraController!.value.aspectRatio,
                                child: _cameraController!.buildPreview(),
                              ),
                            )
                          : const Center(child: CircularProgressIndicator())),
                ),
              ),
              if (_capturedPhoto == null)
                Positioned(
                  bottom: 0, right: 0,
                  child: GestureDetector(
                    onTap: _takePhoto,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(color: Color(0xFF39FF14), shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, color: Colors.black),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_capturedPhoto != null) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => setState(() => _capturedPhoto = null),
            icon: const Icon(Icons.refresh, color: Color(0xFF39FF14)),
            label: const Text('RETAKE', style: TextStyle(color: Color(0xFF39FF14))),
          ),
        ],
      ],
    );
  }

  Widget _buildPhysicalsStep() {
    return Column(
      children: [
        _buildTextField(_heightController, 'Height (cm)', Icons.height, isNumeric: true),
        const SizedBox(height: 14),
        _buildTextField(_weightController, 'Weight (kg)', Icons.monitor_weight_outlined, isNumeric: true),
      ],
    );
  }

  Widget _buildLocationStep() {
    return Column(
      children: [
        _buildDropdown('State',
            ['Haryana', 'Punjab', 'Delhi', 'Karnataka', 'Maharashtra', 'Tamil Nadu', 'Telangana', 'Rajasthan'],
            _selectedState, (v) => setState(() => _selectedState = v!)),
        const SizedBox(height: 14),
        _buildDropdown('District',
            ['Gurgaon', 'Faridabad', 'Hisar', 'Panchkula', 'Ambala', 'Rohtak'],
            _selectedDistrict, (v) => setState(() => _selectedDistrict = v!)),
      ],
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumeric = false,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        prefixIcon: Icon(icon, color: const Color(0xFF39FF14).withOpacity(0.6)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: ['Male', 'Female', 'Other'].map((g) {
          final selected = _selectedGender == g;
          return ChoiceChip(
            label: Text(g),
            selected: selected,
            onSelected: (_) => setState(() => _selectedGender = g),
            selectedColor: const Color(0xFF39FF14).withOpacity(0.2),
            labelStyle: TextStyle(
                color: selected ? const Color(0xFF39FF14) : Colors.white60,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String current, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      value: current,
      onChanged: onChanged,
      dropdownColor: const Color(0xFF1E2128),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
      items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
    );
  }
}
