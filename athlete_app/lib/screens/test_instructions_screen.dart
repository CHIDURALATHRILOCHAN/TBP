import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'camera_recording_screen.dart';

class TestInstructionsScreen extends StatelessWidget {
  final String testType;
  const TestInstructionsScreen({super.key, required this.testType});

  @override
  Widget build(BuildContext context) {
    final instructions = _getInstructionsForTest(testType);

    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFF39FF14).withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.3), width: 2),
                ),
                child: Icon(_getIconForTest(testType), color: const Color(0xFF39FF14), size: 50),
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: Text(
                testType.toUpperCase(),
                style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2),
              ),
            ),
            const SizedBox(height: 40),
            _buildSectionTitle('How to Perform'),
            ...instructions.map((ins) => _buildInstructionItem(ins)).toList(),
            const SizedBox(height: 40),
            _buildSectionTitle('Camera Positioning'),
            _buildCameraGuide(),
            const SizedBox(height: 60),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CameraRecordingScreen(testType: testType))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF39FF14),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text('START TEST', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF39FF14), letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF39FF14), size: 20),
          const SizedBox(width: 15),
          Expanded(child: Text(text, style: GoogleFonts.outfit(fontSize: 16, color: Colors.white.withOpacity(0.8)))),
        ],
      ),
    );
  }

  Widget _buildCameraGuide() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white.withOpacity(0.05))),
      child: Row(
        children: [
          const Icon(Icons.videocam_outlined, color: Colors.white38, size: 40),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              'Place your phone on a stable surface. Ensure your entire body (head to toe) is visible in the frame.',
              style: GoogleFonts.outfit(fontSize: 14, color: Colors.white60),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _getInstructionsForTest(String type) {
    if (type.toLowerCase().contains('sit-up')) {
      return [
        'Lie on your back with knees bent and feet flat on the floor.',
        'Place hands behind your head or crossed on your chest.',
        'Raise your upper body until your elbows touch your knees.',
        'Lower back down and repeat as many times as possible.',
      ];
    } else if (type.toLowerCase().contains('jump')) {
      return [
        'Stand sideways next to a wall.',
        'Reach as high as possible with one hand to mark your standing reach.',
        'Jump as high as you can and touch the wall at the peak of your jump.',
        'Calculate the difference between the two marks.',
      ];
    } else {
      return [
        'Place two markers 20 meters apart.',
        'Run back and forth between markers.',
        'Pivot sharply at each turn.',
        'Each length counts as one lap.',
      ];
    }
  }

  IconData _getIconForTest(String type) {
    if (type.toLowerCase().contains('sit-up')) return Icons.fitness_center_outlined;
    if (type.toLowerCase().contains('jump')) return Icons.bolt_outlined;
    return Icons.directions_run_outlined;
  }
}
