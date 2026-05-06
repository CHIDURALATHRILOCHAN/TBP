class TestResult {
  final String id;
  final String athleteId;
  final String testType;
  final double score;
  final String? benchmarkLevel;
  final bool cheatFlag;
  final String? cheatReason;
  final String? videoUrl;
  final Map<String, dynamic>? rawData;
  final DateTime timestamp;

  TestResult({
    required this.id,
    required this.athleteId,
    required this.testType,
    required this.score,
    this.benchmarkLevel,
    this.cheatFlag = false,
    this.cheatReason,
    this.videoUrl,
    this.rawData,
    required this.timestamp,
  });

  factory TestResult.fromJson(Map<String, dynamic> json) {
    // Handle both 'timestamp' and 'created_at' column names
    final tsRaw = json['timestamp'] ?? json['created_at'];
    final timestamp = tsRaw != null
        ? DateTime.tryParse(tsRaw.toString()) ?? DateTime.now()
        : DateTime.now();

    return TestResult(
      id: json['id']?.toString() ?? '',
      athleteId: json['athlete_id']?.toString() ?? '',
      testType: json['test_type']?.toString() ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0,
      benchmarkLevel: json['benchmark_level'],
      cheatFlag: json['cheat_flag'] ?? false,
      cheatReason: json['cheat_reason'],
      videoUrl: json['video_url'],
      rawData: json['raw_data'],
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'athlete_id': athleteId,
      'test_type': testType,
      'score': score,
      'benchmark_level': benchmarkLevel,
      'cheat_flag': cheatFlag,
      'cheat_reason': cheatReason,
      'video_url': videoUrl,
      'raw_data': rawData,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
