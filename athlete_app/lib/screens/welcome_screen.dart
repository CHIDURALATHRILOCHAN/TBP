import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'registration_screen.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage('assets/welcome_bg.png'), // Pre-defining asset
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.4),
              BlendMode.darken,
            ),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF39FF14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.bolt, color: Colors.black, size: 30),
            ),
            const SizedBox(height: 20),
            Text(
              'SAI TALENT\nSCAN',
              style: GoogleFonts.outfit(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Measure your athletic limits with\nAI-powered real-time assessment.',
              style: GoogleFonts.outfit(
                fontSize: 18,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 50),
            _buildButton(
              context,
              "GET STARTED",
              const Color(0xFF39FF14),
              Colors.black,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationScreen())),
            ),
            const SizedBox(height: 15),
            _buildButton(
              context,
              "I HAVE AN ACCOUNT",
              Colors.white.withOpacity(0.1),
              Colors.white,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              isBorder: true,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: Text(
                  'ADMIN PORTAL',
                  style: GoogleFonts.outfit(
                    color: Colors.white24,
                    letterSpacing: 2,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(BuildContext context, String text, Color bg, Color textCol, VoidCallback onTap, {bool isBorder = false}) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: textCol,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: isBorder ? const BorderSide(color: Colors.white24) : BorderSide.none,
          ),
        ),
        child: Text(text, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }
}
