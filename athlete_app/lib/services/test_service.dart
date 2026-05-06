import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/test_result.dart';
import 'offline_sync_service.dart';

class TestService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetches all test results for a specific athlete.
  /// Falls back to empty list if offline or error.
  Future<List<TestResult>> getAthleteTestResults(String athleteId) async {
    try {
      final response = await _supabase
          .from('test_results')
          .select()
          .eq('athlete_id', athleteId)
          .order('timestamp', ascending: false);
      return (response as List).map((data) => TestResult.fromJson(data)).toList();
    } catch (e) {
      debugPrint('Could not fetch test results: $e');
      return [];
    }
  }

  /// Submits a test result — works online AND offline.
  /// Online: saves directly to Supabase + uploads video.
  /// Offline: saves score locally, syncs to Supabase when internet returns.
  Future<void> submitTestResult({
    required String athleteId,
    required String testType,
    required double score,
    File? videoFile,
    bool cheatFlag = false,
    String? cheatReason,
    Map<String, dynamic>? rawData,
  }) async {
    final syncService = OfflineSyncService();
    final online = await syncService.isOnline();

    // Try to upload video only when online
    String? videoUrl;
    if (online && videoFile != null) {
      try {
        final fileName =
            '${athleteId}_${DateTime.now().millisecondsSinceEpoch}.mp4';
        await _supabase.storage.from('videos').upload(
          fileName,
          videoFile,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );
        videoUrl = _supabase.storage.from('videos').getPublicUrl(fileName);
      } catch (e) {
        debugPrint('Video upload failed (non-critical): $e');
      }
    }

    // Save result (online or offline queue)
    await syncService.saveTestResult(
      athleteId: athleteId,
      testType: testType,
      score: score,
      cheatFlag: cheatFlag,
      cheatReason: cheatReason,
      rawData: {
        ...?rawData,
        if (videoUrl != null) 'video_url': videoUrl,
      },
    );
  }

  /// Manually trigger sync of all pending offline results.
  Future<int> syncOfflineResults() => OfflineSyncService().syncPending();

  /// Returns count of results waiting to be synced.
  Future<int> pendingCount() => OfflineSyncService().pendingCount();
}
