import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/offline_sync_service.dart';
import 'stats_explorer_screen.dart';
import 'dashboard_screen.dart';

class ResultsScreen extends StatefulWidget {
  final String testType;
  final double score;
  final String? videoUrl;
  final String? athleteId; // must be passed in for saving

  const ResultsScreen({
    super.key,
    required this.testType,
    required this.score,
    this.videoUrl,
    this.athleteId,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _saving = false;
  bool _saved = false;
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _autoSave(); // save immediately on screen open
  }

  Future<void> _checkConnectivity() async {
    final online = await OfflineSyncService().isOnline();
    if (mounted) setState(() => _isOnline = online);
  }

  Future<void> _autoSave() async {
    if (_saved || _saving) return;
    setState(() => _saving = true);

    try {
      // Resolve athlete ID if not passed
      String? athleteId = widget.athleteId;
      if (athleteId == null) {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          final rows = await Supabase.instance.client
              .from('athletes')
              .select('id')
              .eq('user_id', user.id)
              .limit(1);
          athleteId = (rows as List).isNotEmpty ? rows.first['id'] as String : null;
        }
      }

      if (athleteId == null) {
        debugPrint('[Results] Could not resolve athlete ID — result not saved.');
        if (mounted) setState(() => _saving = false);
        return;
      }

      await OfflineSyncService().saveTestResult(
        athleteId: athleteId,
        testType: widget.testType,
        score: widget.score,
      );

      if (mounted) setState(() { _saving = false; _saved = true; });
    } catch (e) {
      debugPrint('[Results] Save error: $e');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            children: [
              Text(
                'ASSESSMENT COMPLETE',
                style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF39FF14),
                    letterSpacing: 2),
              ),
              const SizedBox(height: 40),
              _buildScoreModule(),
              const SizedBox(height: 30),
              _buildSaveStatus(),
              const SizedBox(height: 20),
              _buildBenchmarkComparison(),
              const SizedBox(height: 30),
              _buildAIFeedback(),
              const SizedBox(height: 50),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveStatus() {
    if (_saving) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF39FF14)),
          ),
          const SizedBox(width: 10),
          Text('Saving result…',
              style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13)),
        ],
      );
    }

    if (_saved) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _isOnline
              ? Colors.green.withOpacity(0.12)
              : Colors.orange.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isOnline
                ? Colors.green.withOpacity(0.4)
                : Colors.orange.withOpacity(0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isOnline ? Icons.cloud_done_outlined : Icons.cloud_upload_outlined,
              color: _isOnline ? Colors.green : Colors.orange,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              _isOnline
                  ? 'Result saved to cloud ✅'
                  : 'Saved offline — will sync when connected 📶',
              style: GoogleFonts.outfit(
                color: _isOnline ? Colors.green : Colors.orange,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildScoreModule() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2128),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF39FF14).withOpacity(0.05),
              blurRadius: 40,
              spreadRadius: 10)
        ],
      ),
      child: Column(
        children: [
          Text(
            widget.score.toStringAsFixed(widget.score == widget.score.truncate() ? 0 : 1),
            style: GoogleFonts.outfit(
                fontSize: 100,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF39FF14)),
          ),
          Text(
            widget.testType.toUpperCase(),
            style: GoogleFonts.outfit(
                fontSize: 18, color: Colors.white60, letterSpacing: 1),
          ),
        ],
      ),
    );
  }

  Widget _buildBenchmarkComparison() {
    return Row(
      children: [
        _buildComparisonCard('State Avg', '28.4', Icons.analytics_outlined),
        const SizedBox(width: 15),
        _buildComparisonCard('District Rank', '#12', Icons.leaderboard_outlined),
      ],
    );
  }

  Widget _buildComparisonCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Icon(icon, color: Colors.white38, size: 24),
            const SizedBox(height: 10),
            Text(value,
                style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            Text(label,
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.white38)),
          ],
        ),
      ),
    );
  }

  Widget _buildAIFeedback() {
    final feedback = _getAIFeedback();
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
          color: const Color(0xFF39FF14).withOpacity(0.05),
          borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology_outlined, color: Color(0xFF39FF14)),
              const SizedBox(width: 10),
              Text('AI INSIGHTS',
                  style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF39FF14))),
            ],
          ),
          const SizedBox(height: 15),
          Text(feedback,
              style: GoogleFonts.outfit(
                  fontSize: 14, color: Colors.white70, height: 1.5)),
        ],
      ),
    );
  }

  String _getAIFeedback() {
    final s = widget.score;
    final type = widget.testType.toLowerCase();
    if (type.contains('sit') || type.contains('push')) {
      if (s >= 40) return 'Outstanding endurance! You are in the top tier. Keep maintaining this level with regular core workouts.';
      if (s >= 25) return 'Good performance! Focus on improving your last set of reps where fatigue sets in.';
      return 'Keep training! Aim to add 5 more reps each week and focus on form over speed.';
    }
    if (type.contains('jump')) {
      if (s >= 60) return 'Excellent explosive power! Your fast-twitch muscle fibers are well developed.';
      if (s >= 40) return 'Good jump height. Plyometric exercises 3x per week will help push you higher.';
      return 'Focus on squat strength and ankle flexibility to improve your vertical jump.';
    }
    if (type.contains('sprint')) {
      if (s <= 4.5) return 'Elite speed! You have exceptional acceleration. Work on maintaining top speed over 30m.';
      if (s <= 5.5) return 'Above average speed. Work on your starting stance and first 3 steps for a better time.';
      return 'Focus on stride length and frequency drills. Interval training will improve your sprint time.';
    }
    return 'Great effort! Review your technique with your coach and set a target for your next attempt.';
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        // Go to Dashboard
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              // Pop all the way back to dashboard and reload
              Navigator.of(context, rootNavigator: true)
                  .pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.home_outlined, color: Colors.black),
            label: Text('BACK TO DASHBOARD',
                style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    letterSpacing: 1)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF39FF14),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
            ),
          ),
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const StatsExplorerScreen())),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF39FF14), width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
            ),
            child: const Text('VIEW STATE LEADERBOARD',
                style: TextStyle(
                    color: Color(0xFF39FF14), fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text('RETEST',
                    style: TextStyle(color: Colors.white)),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text('SHARE',
                    style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Helper extension
extension on double {
  double truncate() => (this).truncateToDouble();
}
