import 'package:supabase_flutter/supabase_flutter.dart';

class StatsService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetches real-time leaderboard data sorted by highest score
  static Future<List<Map<String, dynamic>>> getLeaderboard(String testType) async {
    try {
      final response = await _supabase
          .from('test_results')
          .select('score, athlete_id, athletes(name, state)')
          .eq('test_type', testType)
          .order('score', ascending: false)
          .limit(10);

      return (response as List).asMap().entries.map((entry) {
        final i = entry.key;
        final data = entry.value;
        final athleteInfo = data['athletes'] as Map<String, dynamic>?;
        return {
          'name': athleteInfo?['name']?.toString() ?? 'Athlete',
          'state': athleteInfo?['state']?.toString() ?? 'India',
          'score': data['score']?.toString() ?? '0',
          'rank': (i + 1).toString(),
        };
      }).toList();
    } catch (e) {
      // Fallback: fetch without join if FK not configured
      try {
        final response = await _supabase
            .from('test_results')
            .select('score, athlete_id')
            .eq('test_type', testType)
            .order('score', ascending: false)
            .limit(10);
        return (response as List).asMap().entries.map((entry) {
          return {
            'name': 'Athlete ${entry.key + 1}',
            'state': 'India',
            'score': entry.value['score']?.toString() ?? '0',
            'rank': (entry.key + 1).toString(),
          };
        }).toList();
      } catch (_) {
        return [];
      }
    }
  }

  /// Fetches the current athlete-specific badges
  static Future<List<Map<String, dynamic>>> getBadges(String athleteId) async {
      // In real app, we check against performance thresholds or a badges table
      final testsResponse = await _supabase.from('test_results').select('test_type, score').eq('athlete_id', athleteId);
      final tests = (testsResponse as List);

      bool hasJump = tests.any((t) => t['test_type'].toString().toLowerCase().contains('jump'));
      bool highCore = tests.any((t) => t['test_type'].toString().toLowerCase().contains('sit') && (t['score'] as num) >= 40);

      return [
        {'title': 'Explosive Start', 'desc': 'Complete first vertical jump', 'unlocked': hasJump, 'icon': 'bolt'},
        {'title': 'Core Master', 'desc': 'Score 40+ sit-ups', 'unlocked': highCore, 'icon': 'fitness_center'},
        {'title': 'Speed Runner', 'desc': 'Complete shuttle run < 10s', 'unlocked': false, 'icon': 'directions_run'},
        {'title': 'State Finalist', 'desc': 'Reach Top 10 in State', 'unlocked': false, 'icon': 'emoji_events'},
      ];
  }
}
