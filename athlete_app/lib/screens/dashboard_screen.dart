import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';
import 'test_instructions_screen.dart';
import 'welcome_screen.dart';
import '../services/athlete_service.dart';
import '../services/test_service.dart';
import '../services/auth_service.dart';
import '../services/offline_sync_service.dart';
import '../models/athlete.dart';
import '../models/test_result.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Athlete? _athlete;
  List<TestResult> _testResults = [];
  bool _loading = true;
  int _pendingSyncCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
    _checkPending();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload whenever this screen comes back into view (e.g. after a test)
    if (!_loading) {
      _loadData();
      _checkPending();
    }
  }

  Future<void> _checkPending() async {
    final count = await OfflineSyncService().pendingCount();
    if (mounted) setState(() => _pendingSyncCount = count);
  }

  Future<void> _loadData() async {
    try {
      final athlete = await AthleteService().getCurrentAthlete();
      List<TestResult> results = [];
      if (athlete != null) {
        results = await TestService().getAthleteTestResults(athlete.id);
      }
      if (mounted) {
        setState(() {
          _athlete = athlete;
          _testResults = results;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    if (hour < 21) return 'Good Evening';
    return 'Good Night';
  }

  String _getGreetingEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '🌅';
    if (hour < 17) return '☀️';
    if (hour < 21) return '🌆';
    return '🌙';
  }

  String _getMotivationalQuote() {
    final quotes = [
      '"Champions are made in the moments they want to quit."',
      '"Your only limit is the one you set yourself."',
      '"Every day is a new opportunity to improve yourself."',
      '"Pain is temporary. Glory is forever."',
      '"Success is the sum of small efforts repeated day in and day out."',
      '"The harder you work, the luckier you get."',
      '"Believe in yourself and all that you are."',
      '"Push yourself because no one else is going to do it for you."',
    ];
    return quotes[Random().nextInt(quotes.length)];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF39FF14)))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    if (_pendingSyncCount > 0) ..._buildSyncBanner(),
                    const SizedBox(height: 20),
                    _buildQuoteCard(),
                    const SizedBox(height: 28),
                    _buildAvailableTests(),
                    const SizedBox(height: 28),
                    _buildPastResults(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  // ── Offline Sync Banner ────────────────────────────────────────────────────
  List<Widget> _buildSyncBanner() {
    return [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_upload_outlined, color: Colors.orange, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$_pendingSyncCount test result${_pendingSyncCount == 1 ? '' : 's'} saved offline — will sync when internet is available.',
                style: GoogleFonts.outfit(color: Colors.orange, fontSize: 13),
              ),
            ),
            TextButton(
              onPressed: () async {
                final synced = await OfflineSyncService().syncPending();
                await _checkPending();
                await _loadData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(synced > 0
                        ? '$synced result${synced == 1 ? '' : 's'} synced! ✅'
                        : 'No internet connection yet.'),
                    backgroundColor: synced > 0 ? Colors.green : Colors.red,
                  ));
                }
              },
              child: Text('Sync Now', style: GoogleFonts.outfit(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
      ),
    ];
  }

  // ── Header: Greeting + Profile ─────────────────────────────────────────────
  Widget _buildHeader() {
    final name = _athlete?.name ?? 'Athlete';
    final firstName = name.split(' ').first;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_getGreeting()} ${_getGreetingEmoji()}',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.55),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                firstName,
                style: GoogleFonts.outfit(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _showProfileSheet(),
          child: _buildAvatar(),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.4), width: 2),
        color: const Color(0xFF39FF14).withOpacity(0.08),
      ),
      child: _athlete?.profileImageUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                _athlete!.profileImageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.person_rounded, color: Color(0xFF39FF14), size: 28),
              ),
            )
          : Center(
              child: Text(
                (_athlete?.name ?? 'A')[0].toUpperCase(),
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF39FF14),
                ),
              ),
            ),
    );
  }

  // ── Motivational Quote Card ────────────────────────────────────────────────
  Widget _buildQuoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF39FF14).withOpacity(0.12),
            const Color(0xFF00DBDE).withOpacity(0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Text('💬', style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _getMotivationalQuote(),
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                color: Colors.white.withOpacity(0.85),
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Available Tests ────────────────────────────────────────────────────────
  Widget _buildAvailableTests() {
    final tests = [
      {
        'title': 'Sit-up Test',
        'desc': 'Core Strength',
        'icon': Icons.fitness_center_outlined,
        'color': const Color(0xFF39FF14),
        'emoji': '💪',
      },
      {
        'title': 'Vertical Jump',
        'desc': 'Explosive Power',
        'icon': Icons.bolt_outlined,
        'color': const Color(0xFF00DBDE),
        'emoji': '⚡',
      },
      {
        'title': 'Shuttle Run',
        'desc': 'Agility & Speed',
        'icon': Icons.directions_run_outlined,
        'color': const Color(0xFFFC00FF),
        'emoji': '🏃',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Tests',
          style: GoogleFonts.outfit(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        ...tests.map((test) => _buildTestCard(test)),
      ],
    );
  }

  Widget _buildTestCard(Map<String, dynamic> test) {
    final color = test['color'] as Color;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TestInstructionsScreen(testType: test['title'] as String),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D24),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.18)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(test['emoji'] as String, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    test['title'] as String,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    test['desc'] as String,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Text(
                'START',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Past Test Results ──────────────────────────────────────────────────────
  Widget _buildPastResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'My Past Records',
              style: GoogleFonts.outfit(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              '${_testResults.length} attempts',
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: Colors.white.withOpacity(0.4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_testResults.isEmpty)
          _buildEmptyResults()
        else
          ..._testResults.map((result) => _buildResultCard(result)),
      ],
    );
  }

  Widget _buildEmptyResults() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 35),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D24),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Text('🏅', style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(
            'No attempts yet',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Take your first test above!',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.white.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(TestResult result) {
    final testColors = {
      'Sit-up Test': const Color(0xFF39FF14),
      'Vertical Jump': const Color(0xFF00DBDE),
      'Shuttle Run': const Color(0xFFFC00FF),
    };
    final testEmojis = {
      'Sit-up Test': '💪',
      'Vertical Jump': '⚡',
      'Shuttle Run': '🏃',
    };
    final color = testColors[result.testType] ?? const Color(0xFF39FF14);
    final emoji = testEmojis[result.testType] ?? '🏅';

    final date = result.timestamp;
    final dateStr =
        '${date.day}/${date.month}/${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.testType,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  dateStr,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
                if (result.cheatFlag)
                  Text(
                    '⚠️ Flagged',
                    style: GoogleFonts.outfit(fontSize: 11, color: Colors.orange),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                result.score.toStringAsFixed(0),
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                'score',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Profile Bottom Sheet ───────────────────────────────────────────────────
  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ProfileSheet(
        athlete: _athlete,
        onUpdated: _loadData, // Refresh dashboard after save
      ),
    );
  }
}

// ── Profile Sheet Widget ───────────────────────────────────────────────────
class _ProfileSheet extends StatefulWidget {
  final Athlete? athlete;
  final VoidCallback onUpdated;
  const _ProfileSheet({required this.athlete, required this.onUpdated});

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  bool _editing = false;
  bool _saving  = false;
  List<Map<String, dynamic>> _realPBs = [];
  bool _loadingPBs = true;

  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _phoneCtrl;
  late String _gender;
  late String _state;
  late String _district;
  @override
  void initState() {
    super.initState();
    final a = widget.athlete;
    _nameCtrl   = TextEditingController(text: a?.name ?? '');
    _ageCtrl    = TextEditingController(text: a?.age.toString() ?? '');
    _heightCtrl = TextEditingController(text: a?.height.toString() ?? '');
    _weightCtrl = TextEditingController(text: a?.weight.toString() ?? '');
    _phoneCtrl  = TextEditingController(text: a?.phone ?? '');
    _gender     = a?.gender ?? 'Male';
    _state      = a?.state ?? 'Haryana';
    _district   = a?.district ?? 'Gurgaon';
    _fetchPBs();
  }

  Future<void> _fetchPBs() async {
    final a = widget.athlete;
    if (a == null) return;
    try {
      final res = await Supabase.instance.client
          .from('test_results')
          .select('test_type, score')
          .eq('athlete_id', a.id)
          .order('score', ascending: false);
      
      final Map<String, double> bests = {};
      for (var row in res) {
        final type = row['test_type'] as String;
        final score = (row['score'] as num).toDouble();
        if (!bests.containsKey(type) || score > bests[type]!) {
          bests[type] = score;
        }
      }

      if (mounted) {
        setState(() {
          _realPBs = bests.entries.map((e) => {'type': e.key, 'score': e.value}).toList();
          _loadingPBs = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingPBs = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _ageCtrl.dispose(); _heightCtrl.dispose();
    _weightCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final a = widget.athlete;
    if (a == null) return;
    setState(() => _saving = true);
    try {
      await AthleteService().updateProfile(a.id, {
        'name': _nameCtrl.text.trim(),
        'age': int.tryParse(_ageCtrl.text) ?? a.age,
        'gender': _gender,
        'state': _state,
        'district': _district,
        'height': double.tryParse(_heightCtrl.text) ?? a.height,
        'weight': double.tryParse(_weightCtrl.text) ?? a.weight,
        'phone': _phoneCtrl.text.trim(),
      });
      setState(() { _editing = false; _saving = false; });
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Profile updated! ✅', style: GoogleFonts.outfit()),
            backgroundColor: const Color(0xFF1E2128),
          ),
        );
      }
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.athlete;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF13161C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),

              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'My Profile',
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  if (!_saving)
                    TextButton.icon(
                      onPressed: () {
                        if (_editing) {
                          _saveProfile();
                        } else {
                          setState(() => _editing = true);
                        }
                      },
                      icon: Icon(_editing ? Icons.check_circle : Icons.edit_outlined,
                          color: const Color(0xFF39FF14), size: 18),
                      label: Text(
                        _editing ? 'Save' : 'Edit',
                        style: GoogleFonts.outfit(color: const Color(0xFF39FF14), fontWeight: FontWeight.bold),
                      ),
                    )
                  else
                    const SizedBox(width: 24, height: 24,
                        child: CircularProgressIndicator(color: Color(0xFF39FF14), strokeWidth: 2)),
                ],
              ),
              const SizedBox(height: 16),

              // Avatar
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFF39FF14).withOpacity(0.4), width: 2),
                  color: const Color(0xFF39FF14).withOpacity(0.08),
                ),
                child: a?.profileImageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(a!.profileImageUrl!, fit: BoxFit.cover),
                      )
                    : Center(
                        child: Text(
                          (a?.name ?? 'A')[0].toUpperCase(),
                          style: GoogleFonts.outfit(fontSize: 30, fontWeight: FontWeight.bold, color: const Color(0xFF39FF14)),
                        ),
                      ),
              ),
              const SizedBox(height: 22),

              // Fields
              if (_editing) ...[
                _editField('Full Name', _nameCtrl, Icons.person_outline),
                _editField('Age', _ageCtrl, Icons.cake_outlined, isNumeric: true),
                _editField('Height (cm)', _heightCtrl, Icons.height, isNumeric: true),
                _editField('Weight (kg)', _weightCtrl, Icons.monitor_weight_outlined, isNumeric: true),
                _editField('Phone', _phoneCtrl, Icons.phone_outlined, isNumeric: true),
                _dropdownField('Gender', ['Male', 'Female', 'Other'], _gender, (v) => setState(() => _gender = v!)),
                _dropdownField('State', ['Haryana', 'Punjab', 'Delhi', 'Karnataka', 'Maharashtra', 'Tamil Nadu', 'Telangana', 'Rajasthan'], _state, (v) => setState(() => _state = v!)),
                _dropdownField('District', ['Gurgaon', 'Faridabad', 'Hisar', 'Panchkula', 'Ambala', 'Rohtak'], _district, (v) => setState(() => _district = v!)),
              ] else ...[
                _infoGrid(a),
              ],

              const SizedBox(height: 20),

              // Cancel edit or Logout
              if (_editing)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _editing = false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.white54)),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      // Sign out first, then navigate — never pop the sheet's
                      // context before navigating or it becomes a dead context.
                      await AuthService().signOut();
                      if (context.mounted) {
                        Navigator.of(context, rootNavigator: true)
                            .pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const WelcomeScreen()),
                          (_) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout, color: Colors.redAccent, size: 18),
                    label: Text('Sign Out', style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoGrid(Athlete? a) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.6,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _infoTile('Full Name', a?.name ?? '-', Icons.person_outline),
            _infoTile('Phone', a?.phone ?? '-', Icons.phone_outlined),
            _infoTile('Age', '${a?.age ?? '-'} yrs', Icons.cake_outlined),
            _infoTile('Gender', a?.gender ?? '-', Icons.wc),
            _infoTile('Height', '${a?.height ?? '-'} cm', Icons.height),
            _infoTile('Weight', '${a?.weight ?? '-'} kg', Icons.monitor_weight_outlined),
          ],
        ),
        const SizedBox(height: 30),
        Text(
          'YOUR BEST PERFORMANCES',
          style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white24, letterSpacing: 1.5),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Column(
            children: _loadingPBs 
                ? [const Center(child: CircularProgressIndicator(color: Color(0xFF39FF14)))]
                : _realPBs.isEmpty 
                    ? [const Text('No test records yet.', style: TextStyle(color: Colors.white24))]
                    : _realPBs.map((pb) => Column(
                        children: [
                          _statRow(pb['type'], '${pb['score']}'),
                          if (pb != _realPBs.last) const Divider(color: Colors.white10, height: 20),
                        ],
                      )).toList(),
          ),
        ),
      ],
    );
  }

  Widget _statRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w500)),
        Text(value, style: GoogleFonts.outfit(color: const Color(0xFF39FF14), fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _infoTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2229),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: const Color(0xFF39FF14)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: GoogleFonts.outfit(fontSize: 9.5, color: Colors.white.withOpacity(0.35))),
                Text(value, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editField(String label, TextEditingController ctrl, IconData icon, {bool isNumeric = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54),
          prefixIcon: Icon(icon, color: const Color(0xFF39FF14), size: 18),
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _dropdownField(String label, List<String> items, String current, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: items.contains(current) ? current : items.first,
        onChanged: onChanged,
        dropdownColor: const Color(0xFF1E2128),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54),
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
        items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
      ),
    );
  }
}
