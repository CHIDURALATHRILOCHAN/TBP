import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/stats_service.dart';
import '../services/athlete_service.dart';

class StatsExplorerScreen extends StatefulWidget {
  const StatsExplorerScreen({super.key});

  @override
  State<StatsExplorerScreen> createState() => _StatsExplorerScreenState();
}

class _StatsExplorerScreenState extends State<StatsExplorerScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      appBar: AppBar(
        title: Text('RANKINGS & BADGES', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF39FF14),
          dividerColor: Colors.white10,
          labelColor: const Color(0xFF39FF14),
          unselectedLabelColor: Colors.white38,
          tabs: const [Tab(text: 'LEADERBOARD'), Tab(text: 'MY BADGES')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildLeaderboardTab(), _buildBadgesTab()],
      ),
    );
  }

  Widget _buildLeaderboardTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: StatsService.getLeaderboard('Sit-ups'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF39FF14)));
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('No assessments recorded yet.', style: TextStyle(color: Colors.white38)));
        
        final riders = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: riders.length,
          itemBuilder: (context, index) {
            final rider = riders[index];
            bool isTop3 = index < 3;
            // Existing logic
            return Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: BoxDecoration(
                color: isTop3 ? const Color(0xFF39FF14).withOpacity(0.05) : Colors.white.withOpacity(0.02),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: isTop3 ? const Color(0xFF39FF14).withOpacity(0.2) : Colors.white10),
              ),
              child: Row(
                children: [
                  Text('#${index + 1}', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w900, color: isTop3 ? const Color(0xFF39FF14) : Colors.white38)),
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rider['name'].toString(), style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text(rider['state'].toString(), style: GoogleFonts.outfit(fontSize: 12, color: Colors.white38)),
                    ],
                  ),
                  const Spacer(),
                  Text(rider['score'].toString(), style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF39FF14))),
                ],
              ),
            );
          },
        );
      }
    );
  }

  Widget _buildBadgesTab() {
    final future = AthleteService().getCurrentAthlete().then(
      (athlete) => StatsService.getBadges(athlete?.id ?? ''),
    );
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF39FF14)));
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('No badges earned yet.', style: TextStyle(color: Colors.white38)));
        
        final badges = snapshot.data!;
        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15, childAspectRatio: 0.8),
          itemCount: badges.length,
          itemBuilder: (context, index) {
            final b = badges[index];
            bool unlocked = b['unlocked'] as bool;
            return Opacity(
              opacity: unlocked ? 1.0 : 0.4,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: unlocked ? const Color(0xFF39FF14).withOpacity(0.3) : Colors.white10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_getBadgeIcon(b['icon']), color: unlocked ? const Color(0xFF39FF14) : Colors.white24, size: 40),
                    const SizedBox(height: 15),
                    Text(b['title'], textAlign: TextAlign.center, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 5),
                    Text(b['desc'], textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 10, color: Colors.white38)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _getBadgeIcon(String icon) {
    if (icon == 'bolt') return Icons.bolt;
    if (icon == 'fitness_center') return Icons.fitness_center;
    if (icon == 'directions_run') return Icons.directions_run;
    return Icons.emoji_events;
  }
}
