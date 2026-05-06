import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/athlete.dart';

class AthleteService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Generic retry wrapper for Supabase calls to improve reliability
  Future<T?> _retry<T>(Future<T?> Function() call, {int attempts = 3}) async {
    int count = 0;
    while (count < attempts) {
      try {
        return await call();
      } catch (e) {
        count++;
        debugPrint('Supabase call failed (Attempt $count/$attempts): $e');
        if (count >= attempts) rethrow;
        await Future.delayed(Duration(seconds: count * 2)); // Exponential backoff
      }
    }
    return null;
  }

  /// Get current athlete profile
  Future<Athlete?> getProfile(String userId) async {
    return _retry(() async {
      final response = await _supabase
          .from('athletes')
          .select()
          .eq('user_id', userId)
          .limit(1);
      
      if (response == null || (response as List).isEmpty) return null;
      return Athlete.fromJson(response.first);
    });
  }

  /// Get current authenticated athlete profile
  Future<Athlete?> getCurrentAthlete() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        debugPrint('No active Supabase user found.');
        return null;
      }
      return getProfile(user.id);
    } catch (e) {
      debugPrint('Error getting current athlete: $e');
      return null;
    }
  }

  /// Create or update athlete profile
  Future<Athlete?> saveProfile(Athlete athlete) async {
    return _retry(() async {
      final response = await _supabase.from('athletes')
          .upsert(athlete.toJson())
          .select()
          .limit(1);
      
      if (response == null || (response as List).isEmpty) return null;
      return Athlete.fromJson(response.first);
    });
  }

  /// Update specific fields of the athlete profile
  Future<Athlete?> updateProfile(String athleteId, Map<String, dynamic> fields) async {
    return _retry(() async {
      final response = await _supabase
          .from('athletes')
          .update(fields)
          .eq('id', athleteId)
          .select()
          .maybeSingle();
      
      if (response == null) return null;
      return Athlete.fromJson(response);
    });
  }

  /// Upload athlete profile photo to Supabase Storage
  Future<String?> uploadProfilePhoto(String userId, String filePath) async {
    return _retry(() async {
      final file = File(filePath);
      final fileName = 'profile_$userId.jpg';
      final path = 'avatars/$fileName';

      await _supabase.storage.from('profiles').upload(
        path,
        file,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
      );

      return _supabase.storage.from('profiles').getPublicUrl(path);
    });
  }
}
