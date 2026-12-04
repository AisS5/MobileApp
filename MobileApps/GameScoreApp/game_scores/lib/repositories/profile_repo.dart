import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profiles.dart';

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  Future<UserProfile?> getProfile(String userId) async {
    final response = await _client
        .from('profiles')
        .select('id, username, created_at')
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    return UserProfile.fromMap(response);
  }

  Future<UserProfile?> fetchProfile()async {
    final user = _client.auth.currentUser?.id;
    if(user == null) return null;
    return getProfile(user);
  }

  Future<bool> isUsernameTaken(String username) async {
    final clean = username.trim();
    if(clean.isEmpty) return false;

    final data = await _client.from('profiles').select('id').eq('username', clean).maybeSingle();
    return data != null;
  }

  Future<UserProfile> updateUsername({
    required String userId,
    required String username,
  }) async {
    final clean = username.trim();
    final update = await _client.from('profiles').update({'username': clean}).eq('id', userId).select().single();
    return UserProfile.fromMap(update);
  }
}