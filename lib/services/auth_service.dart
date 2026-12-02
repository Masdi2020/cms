import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService(this._client);
  final SupabaseClient _client;

  Future<void> login(String identity, String password) async {
    final value = identity.trim();
    var email = value;
    if (!value.contains('@')) {
      final result = await _client.rpc(
        'email_for_username',
        params: {'p_username': value.toLowerCase()},
      );
      if (result is! String || result.isEmpty) {
        throw const AuthException('Invalid login credentials');
      }
      email = result;
    }
    await _client.auth.signInWithPassword(email: email, password: password);
  }
}
