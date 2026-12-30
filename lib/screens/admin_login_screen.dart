import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/logger.dart';
import '../core/ui.dart';
import '../widgets/top_bar.dart';
import 'admin_screen.dart';

/// Admin sign-in with a username and a password.
/// The username "admin" becomes the Firebase e-mail  admin@admin.siraj.app  (a full e-mail also works).
/// After signing in, the account must exist in the Firestore collection  admins  - otherwise it is refused.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final u = _u.text.trim();
    final p = _p.text;
    if (u.isEmpty || p.isEmpty) {
      setState(() => _err = tr('Enter username and password'));
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final email = u.contains('@') ? u : '${u.toLowerCase()}@admin.siraj.app';
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: p);
      final snap = await Db.fs.collection('admins').doc(cred.user!.uid).get();
      if (!snap.exists) {
        await FirebaseAuth.instance.signOut();
        if (mounted) setState(() => _err = tr('This account is not an admin.'));
      } else {
        AppLog.audit('admin.login');
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const AdminScreen()));
        return;
      }
    } on FirebaseAuthException {
      if (mounted) setState(() => _err = tr('Wrong username or password.'));
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Admin login')),
        actions: const [ThemeButton(), LangButton(), SizedBox(width: 6)],
      ),
      body: AppBg(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FadeSlide(
                child: Glass(
                  radius: 28,
                  blur: 0,
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                    colors: [t.accentBright, t.accent])),
                            child: Icon(Icons.admin_panel_settings_outlined,
                                size: 36, color: t.onAccent),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(tr('Admin panel'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 26,
                                color: t.accentBright)),
                        const SizedBox(height: 4),
                        Text(tr('Only the app owner can enter here.'),
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: context.muted, fontSize: 13)),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _u,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                              labelText: tr('Username'),
                              prefixIcon:
                                  const Icon(Icons.person_outline_rounded)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _p,
                          obscureText: true,
                          onSubmitted: (_) => _go(),
                          decoration: InputDecoration(
                              labelText: tr('Password'),
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded)),
                        ),
                        if (_err != null) ...[
                          const SizedBox(height: 12),
                          Text(_err!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 18),
                        GradientButton(
                            label: tr('Sign in'), busy: _busy, onTap: _go),
                      ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
