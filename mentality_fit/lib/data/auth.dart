/// Giriş altyapısı. Uygulama [AuthService] arayüzüne bağlı;
/// gerçek Google girişi için Firebase / Google Cloud projesi (OAuth istemcisi,
/// google-services.json, SHA-1) hazır olunca [GoogleAuthService] yazılıp
/// [authService] ona çevrilecek.
class AuthUser {
  final String id;
  final String displayName;
  final String email;
  final String provider;
  const AuthUser(
      {required this.id, required this.displayName, required this.email, this.provider = 'google'});

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': displayName, 'email': email, 'provider': provider};
  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
      id: j['id'] as String,
      displayName: j['name'] as String,
      email: j['email'] as String,
      provider: j['provider'] as String? ?? 'google');
}

abstract class AuthService {
  Future<AuthUser?> signInWithGoogle({required String suggestedName});
  Future<void> signOut();
}

/// Demo: Google penceresi yerine anında demo hesabıyla giriş yapar.
class DemoGoogleAuthService implements AuthService {
  @override
  Future<AuthUser?> signInWithGoogle({required String suggestedName}) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return AuthUser(
      id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
      displayName: suggestedName,
      email: 'demo hesap',
    );
  }

  @override
  Future<void> signOut() async {}
}

AuthService authService = DemoGoogleAuthService();
