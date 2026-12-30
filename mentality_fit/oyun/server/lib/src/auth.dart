/// Verifies the bearer token sent with the WebSocket upgrade request.
abstract class TokenVerifier {
  /// Returns the verified player id, or null when the token is invalid.
  Future<String?> verify(String token);
}

/// DEVELOPMENT ONLY. Accepts tokens of the form `dev:<playerId>`.
/// Enabled by starting the server with ARENA_DEV_AUTH=true.
class DevTokenVerifier implements TokenVerifier {
  const DevTokenVerifier();

  @override
  Future<String?> verify(String token) async {
    if (!token.startsWith('dev:')) return null;
    final id = token.substring(4);
    if (id.isEmpty || id.length > 64) return null;
    return id;
  }
}

// TODO(production): implement FirebaseIdTokenVerifier. It must check the RS256
// signature against Google's securetoken certificates, and check `aud` equals
// the Firebase project id, `iss` equals https://securetoken.google.com/<id>,
// and that `exp` has not passed. Only then return the token's `sub` (uid).
