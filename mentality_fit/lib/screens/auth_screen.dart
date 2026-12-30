import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/spor_yemek.dart';
import '../theme.dart';

/// Giriş ve kayıt. Hesaplar bu cihazda tutulur.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _again = TextEditingController();
  bool? _signIn; // null: cihazda hesap varsa giriş, yoksa kayıt
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_user, _pass, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(bool signIn) async {
    if (!signIn && _pass.text != _again.text) {
      setState(() => _error = 'Şifreler aynı değil.');
      return;
    }
    FocusScope.of(context).unfocus();
    final store = StoreScope.of(context);
    final nav = Navigator.of(context);
    final pushed = nav.canPop();
    setState(() {
      _busy = true;
      _error = null;
    });
    // Şifre özeti hesaplanırken düğmenin beklediği görülsün.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final error = signIn
        ? await store.signIn(_user.text, _pass.text)
        : await store.register(_user.text, _pass.text, onCarry: moveGuestKitchen);
    if (error == null && pushed) {
      nav.popUntil((r) => r.isFirst);
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final signIn = _signIn ?? store.hasAccounts;
    final canPop = Navigator.of(context).canPop();
    Widget field(TextEditingController c, String label,
            {bool secret = false, List<String>? hints, bool last = false}) =>
        TextField(
          controller: c,
          obscureText: secret && !_show,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: hints,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          onSubmitted: last && !_busy ? (_) => _submit(signIn) : null,
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: secret && c == _pass
                ? IconButton(
                    tooltip: _show ? 'Şifreyi gizle' : 'Şifreyi göster',
                    onPressed: () => setState(() => _show = !_show),
                    icon: Icon(
                        _show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  )
                : null,
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 28), children: [
          Row(children: [
            if (canPop)
              IconButton(
                  tooltip: 'Geri',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded)),
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(8),
              decoration:
                  BoxDecoration(color: MFColors.surface, borderRadius: BorderRadius.circular(20)),
              child: Image.asset('assets/logo.png', semanticLabel: 'MENTALITY FIT'),
            ),
          ]),
          const SizedBox(height: 24),
          Text(signIn ? 'Giriş yap' : 'Hesap oluştur', style: MFText.display),
          const SizedBox(height: 10),
          Text(
              signIn
                  ? 'Setlerin, kilon, suyun ve tariflerin kaldığı yerden devam etsin.'
                  : store.isGuest
                      ? 'Misafirken girdiğin her şey yeni hesabına taşınır.'
                      : 'Setlerin, kilon, suyun ve tariflerin hesabında birikir.',
              style: MFText.muted),
          const SizedBox(height: 24),
          AutofillGroup(
            child: Column(children: [
              field(_user, 'Kullanıcı adı', hints: const [AutofillHints.username]),
              const SizedBox(height: 14),
              field(_pass, 'Şifre',
                  secret: true,
                  last: signIn,
                  hints: [signIn ? AutofillHints.password : AutofillHints.newPassword]),
              if (!signIn) ...[
                const SizedBox(height: 14),
                field(_again, 'Şifre tekrar', secret: true, last: true),
              ],
            ]),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Row(children: [
                const Icon(Icons.error_rounded, color: MFColors.textSoft, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(_error!,
                        style: MFText.body.copyWith(
                            color: MFColors.textSoft, fontWeight: FontWeight.w700))),
              ]),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _busy ? null : () => _submit(signIn),
            child: Text(_busy
                ? 'Bekle…'
                : signIn
                    ? 'Giriş yap'
                    : 'Hesabı oluştur'),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _signIn = !signIn;
                      _error = null;
                    }),
            style: TextButton.styleFrom(foregroundColor: MFColors.text),
            child: Text(signIn ? 'Hesabın yok mu? Oluştur' : 'Hesabın var mı? Giriş yap',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          if (!store.signedIn)
            TextButton(
              onPressed: _busy ? null : store.continueAsGuest,
              style: TextButton.styleFrom(foregroundColor: MFColors.textSoft),
              child: const Text('Şimdilik hesapsız devam et',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 14),
          const Text(
              'Hesap ve kayıtlar yalnızca bu telefonda durur. Şifre unutulursa geri '
              'getirilemez, uygulama silinirse kayıtlar da silinir.',
              textAlign: TextAlign.center,
              style: MFText.small),
        ]),
      ),
    );
  }
}
