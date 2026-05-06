import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/welcome_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'services/offline_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Supabase initialization
  await Supabase.initialize(
    url: 'https://vfogiskxqsphyrqxkevz.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZmb2dpc2t4cXNwaHlycXhrZXZ6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzUxOTA1ODMsImV4cCI6MjA5MDc2NjU4M30.A-s4ryCX826fQqodRsmFhRUbj8xeDdi4hzfkujQEtF8',
  );

  // Start offline sync service — listens for internet and auto-syncs
  await OfflineSyncService().init();

  runApp(
    MultiProvider(
      providers: [
        Provider<String>(create: (_) => 'initial'), // Added dummy provider to avoid MultiProvider crash
      ],
      child: const SAITalentScanApp(),
    ),
  );
}

class SAITalentScanApp extends StatelessWidget {
  const SAITalentScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SAI TalentScan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF39FF14),
          brightness: Brightness.dark,
          primary: const Color(0xFF39FF14),
          secondary: const Color(0xFF00DBDE),
          surface: const Color(0xFF1E2128),
        ),
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E2128),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.white.withOpacity(0.05)),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    
    // Always go to WelcomeScreen — users must log in manually each session.
    // Sign out any stale background session first so "2 sign-outs" bug is gone.
    Future.delayed(const Duration(seconds: 2), () async {
      if (mounted) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          await Supabase.instance.client.auth.signOut();
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1115), Color(0xFF1E2128)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _animation,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF39FF14).withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.5), width: 2),
                ),
                child: const Icon(Icons.sports_basketball, size: 60, color: Color(0xFF39FF14)),
              ),
            ),
            const SizedBox(height: 30),
            Text(
              'SAI TALENTSCAN',
              style: GoogleFonts.outfit(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'AI-Based Sports Assessment',
              style: GoogleFonts.outfit(
                fontSize: 16,
                color: Colors.white.withOpacity(0.6),
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
