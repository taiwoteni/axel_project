import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';

/// Auth for the backend-backed features.
///
/// Two paths are supported during the migration:
///  - [ensureToken]: reuse the app's existing Firebase Auth session — the client's
///    Firebase ID token is exactly what axel_backend verifies, so migrated features
///    work without changing the legacy login flow. This is the default.
///  - [login]: authenticate straight against the backend (`POST /api/auth/login`) and
///    store the returned token. Useful for a pure client→API→Firebase flow and for
///    testing the endpoint; the migration target for the rest of the app.
class AuthRepository {
  static const _tokenKey = 'backend_id_token';

  /// Make sure ApiClient has a bearer token, minting one from the current Firebase
  /// session if needed. Returns the token, or null if nobody is signed in.
  Future<String?> ensureToken({bool forceRefresh = false}) async {
    if (!forceRefresh && ApiClient.instance.token != null) {
      return ApiClient.instance.token;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final token = await user.getIdToken(forceRefresh);
    ApiClient.instance.setToken(token);
    return token;
  }

  /// Authenticate against the backend and persist the returned ID token.
  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await ApiClient.instance
        .postJson('/api/auth/login', {'email': email, 'password': password});
    final token = data['idToken']?.toString();
    if (token != null) {
      ApiClient.instance.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
    }
    return data;
  }

  Future<Map<String, dynamic>> session() =>
      ApiClient.instance.getJson('/api/auth/session');
}
