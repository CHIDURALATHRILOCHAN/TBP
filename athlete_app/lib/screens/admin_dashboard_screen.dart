import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'welcome_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _supabase = Supabase.instance.client;
  String _searchQuery = '';
  bool _loadingStats = true;
  bool _loadingAthletes = true;

  int _totalAthletes = 0;
  int _totalTests = 0;
  double _avgScore = 0;

  List<Map<String, dynamic>> _athletes = [];
  final Set<int> _expandedCards = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadStats(), _loadAthletes()]);
  }

  Future<void> _loadStats() async {
    try {
      final athletes = await _supabase.from('athletes').select('id');
      final tests = await _supabase.from('test_results').select('score');
      if (mounted) {
        setState(() {
          _totalAthletes = (athletes as List).length;
          _totalTests = (tests as List).length;
          if (tests.isNotEmpty) {
            _avgScore = tests
                    .map((t) => (t['score'] as num).toDouble())
                    .reduce((a, b) => a + b) /
                tests.length;
          }
          _loadingStats = false;
        });
      }
    } catch (e) {
      debugPrint('Stats error: $e');
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<void> _loadAthletes() async {
    try {
      // Fetch athletes
      final athleteRows =
          await _supabase.from('athletes').select().order('name');

      // Fetch all test results
      final testRows = await _supabase
          .from('test_results')
          .select('athlete_id, score, test_type');

      // Group tests by athlete
      final Map<String, List<Map<String, dynamic>>> testMap = {};
      for (final t in (testRows as List)) {
        final id = t['athlete_id'] as String;
        testMap.putIfAbsent(id, () => []).add(Map<String, dynamic>.from(t));
      }

      // Merge
      final combined = (athleteRows as List).map((a) {
        final m = Map<String, dynamic>.from(a);
        m['test_results'] = testMap[m['id']] ?? [];
        return m;
      }).toList();

      if (mounted) {
        setState(() {
          _athletes = combined;
          _loadingAthletes = false;
        });
      }
    } catch (e) {
      debugPrint('Athletes error: $e');
      if (mounted) setState(() => _loadingAthletes = false);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _athletes;
    return _athletes
        .where((a) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _signOut() async {
    await _supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _loadingStats = true;
            _loadingAthletes = true;
            _athletes = [];
            _expandedCards.clear();
          });
          await _loadAll();
        },
        color: const Color(0xFF39FF14),
        backgroundColor: const Color(0xFF1E2128),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── App Bar ─────────────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 110,
              floating: true,
              pinned: true,
              backgroundColor: const Color(0xFF0F1115),
              elevation: 0,
              automaticallyImplyLeading: false,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'ADMIN PORTAL',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    letterSpacing: 1.5,
                    color: Colors.white,
                  ),
                ),
                centerTitle: false,
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              ),
              actions: [
                IconButton(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout_rounded, color: Colors.white70),
                  tooltip: 'Sign Out',
                ),
                const SizedBox(width: 8),
              ],
            ),

            // ── Stats ────────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _statCard('Athletes', _loadingStats ? '…' : '$_totalAthletes',
                          Icons.people_outline, const Color(0xFF39FF14)),
                      const SizedBox(width: 12),
                      _statCard('Tests Taken', _loadingStats ? '…' : '$_totalTests',
                          Icons.analytics_outlined, Colors.blueAccent),
                      const SizedBox(width: 12),
                      _statCard('Avg Score', _loadingStats ? '…' : _avgScore.toStringAsFixed(1),
                          Icons.trending_up, Colors.orangeAccent),
                    ]),
                    const SizedBox(height: 24),

                    // Search
                    TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search athlete by name...',
                        hintStyle: const TextStyle(color: Colors.white24),
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF39FF14)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text('ATHLETE DIRECTORY',
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white38,
                            letterSpacing: 2)),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // ── Athlete Cards ────────────────────────────────────────────────
            _loadingAthletes
                ? const SliverFillRemaining(
                    child: Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF39FF14))),
                  )
                : _filtered.isEmpty
                    ? SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.people_outline,
                                  color: Colors.white24, size: 64),
                              const SizedBox(height: 16),
                              Text(
                                _athletes.isEmpty
                                    ? 'No athletes registered yet.'
                                    : 'No results for "$_searchQuery"',
                                style: const TextStyle(color: Colors.white38),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _athleteCard(_filtered[i], i),
                          childCount: _filtered.length,
                        ),
                      ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  // ── Custom Expandable Athlete Card ────────────────────────────────────────
  Widget _athleteCard(Map<String, dynamic> athlete, int index) {
    final tests = (athlete['test_results'] as List?) ?? [];
    final avgScore = tests.isEmpty
        ? 0.0
        : tests.map((t) => (t['score'] as num).toDouble()).reduce((a, b) => a + b) /
            tests.length;

    final imageUrl = athlete['profile_image_url'] as String?;
    final isExpanded = _expandedCards.contains(index);
    final name = (athlete['name'] ?? 'Unknown') as String;

    return GestureDetector(
      onTap: () => setState(() {
        if (isExpanded) {
          _expandedCards.remove(index);
        } else {
          _expandedCards.add(index);
        }
      }),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2128),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isExpanded
                ? const Color(0xFF39FF14).withOpacity(0.3)
                : Colors.white.withOpacity(0.05),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Row ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF39FF14), width: 2),
                      color: const Color(0xFF39FF14).withOpacity(0.1),
                      image: imageUrl != null
                          ? DecorationImage(
                              image: NetworkImage(imageUrl), fit: BoxFit.cover)
                          : null,
                    ),
                    child: imageUrl == null
                        ? Center(
                            child: Text(
                              name[0].toUpperCase(),
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF39FF14),
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),

                  // Name + subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Colors.white)),
                        const SizedBox(height: 3),
                        Text(
                          '${athlete['state'] ?? 'N/A'} • ${tests.length} Test Record${tests.length == 1 ? '' : 's'}',
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  // Avg Score
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        avgScore.toStringAsFixed(1),
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF39FF14),
                        ),
                      ),
                      const Text('AVG',
                          style: TextStyle(
                              fontSize: 9,
                              color: Colors.white24,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),

                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.white38),
                  ),
                ],
              ),
            ),

            // ── Expanded Details ───────────────────────────────────────────
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: isExpanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Divider(color: const Color(0xFF39FF14).withOpacity(0.15), height: 1),
                    const SizedBox(height: 16),

                    // Info grid
                    Row(
                      children: [
                        Expanded(child: _detailTile('Phone', athlete['phone'] ?? 'N/A', Icons.phone_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _detailTile('Age', '${athlete['age'] ?? '-'} yrs', Icons.cake_outlined)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _detailTile('Height', '${athlete['height'] ?? '-'} cm', Icons.height)),
                        const SizedBox(width: 10),
                        Expanded(child: _detailTile('Weight', '${athlete['weight'] ?? '-'} kg', Icons.monitor_weight_outlined)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _detailTile('Gender', athlete['gender'] ?? 'N/A', Icons.wc)),
                        const SizedBox(width: 10),
                        Expanded(child: _detailTile('District', athlete['district'] ?? 'N/A', Icons.place_outlined)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        const Icon(Icons.bar_chart_rounded,
                            size: 14, color: Color(0xFF39FF14)),
                        const SizedBox(width: 8),
                        Text('TEST RECORDS',
                            style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.white38,
                                letterSpacing: 1.5)),
                      ],
                    ),
                    const SizedBox(height: 12),

                    tests.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.03),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.white24, size: 18),
                                SizedBox(width: 10),
                                Text('No tests recorded yet.',
                                    style: TextStyle(
                                        color: Colors.white38, fontSize: 13)),
                              ],
                            ),
                          )
                        : Column(
                            children: tests.map<Widget>((t) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.04),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(t['test_type'] ?? 'Test',
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w500)),
                                    Text('${t['score']} pts',
                                        style: const TextStyle(
                                          color: Color(0xFF39FF14),
                                          fontWeight: FontWeight.bold,
                                        )),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ],
                ),
              ),
              secondChild: const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────────────
  Widget _detailTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF39FF14)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 10)),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2128),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            Text(value,
                style: GoogleFonts.outfit(
                    fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
            Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 10,
                    color: Colors.white38,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }
}
