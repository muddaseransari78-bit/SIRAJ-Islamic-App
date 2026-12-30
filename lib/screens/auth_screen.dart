import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'admin_login_screen.dart';

/// Opens the login page when nobody is signed in. Returns true when the user is signed in afterwards.
/// SIRAJ itself opens without an account; this is only asked for when something has to be saved.
Future<bool> ensureLogin(BuildContext context) async {
  if (!Db.isGuest) return true;
  await Navigator.of(context)
      .push(SirajRoute<void>(builder: (_) => const AuthScreen()));
  return !Db.isGuest;
}

class AuthScreen extends StatefulWidget {
  final bool startOnRegister;
  const AuthScreen({super.key, this.startOnRegister = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _login = !widget.startOnRegister;
  bool _busy = false, _hide = true;
  String? _err = Db.notice;

  @override
  void initState() {
    super.initState();
    Db.notice = null;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _msg(String code) {
    switch (code) {
      case 'invalid-email':
        return tr('The email address is not valid.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return tr('Wrong email or password.');
      case 'email-already-in-use':
        return tr('This email is already registered.');
      case 'weak-password':
        return tr('Use a password of at least 6 characters.');
      case 'network-request-failed':
        return tr('Please check your internet connection.');
      case 'too-many-requests':
        return tr('Too many attempts. Please try again in a little while.');
      case 'operation-not-allowed':
        return tr('Email and password sign-in is not enabled for this app.');
      default:
        return '${tr('Something went wrong')}: $code';
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (_login) {
        await auth.signInWithEmailAndPassword(
            email: _email.text.trim(), password: _pass.text);
      } else {
        try {
          final st = await FirebaseFirestore.instance
              .collection('settings')
              .doc('app')
              .get();
          if (st.data()?['registrationEnabled'] == false) {
            if (mounted)
              setState(
                  () => _err = tr('New registrations are closed right now.'));
            if (mounted) setState(() => _busy = false);
            return;
          }
        } catch (_) {}
        final cr = await auth.createUserWithEmailAndPassword(
            email: _email.text.trim(), password: _pass.text);
        final name = _name.text.trim();
        await cr.user!.updateDisplayName(name);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cr.user!.uid)
            .set({
          'name': name,
          'email': _email.text.trim(),
          'city': 'Lahore',
          'country': 'Pakistan',
          'method': 1,
          'theme': themeId.value,
          'lang': langId.value,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      if (mounted) Navigator.of(context).maybePop();
      return;
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _err = _msg(e.code));
    } catch (e) {
      if (mounted) setState(() => _err = '${tr('Something went wrong')}: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _reset() async {
    final mail = _email.text.trim();
    if (mail.isEmpty || !mail.contains('@')) {
      setState(() => _err =
          tr('Type your email above first, then press "Forgot password".'));
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
      if (mounted) context.toast('${tr('A reset link was sent to')} $mail');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _err = _msg(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 56, 22, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Reveal(
                  from: RevealFrom.zoom,
                  child: Glass(
                    radius: 32,
                    blur: 18,
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
                    child: Form(
                      key: _form,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        PopIn(
                            child: Aura(
                                color: t.accent,
                                blur: 34,
                                child: ClipRRect(
                                    borderRadius: BorderRadius.circular(26),
                                    child: const AppLogo(
                                        size: 84, small: false)))),
                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: Mo.quick,
                          child: Text(
                            _login
                                ? tr('Welcome back to SIRAJ')
                                : tr('Create your account'),
                            key: ValueKey(_login),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 28,
                                height: 1.15,
                                color: t.accentBright),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                            _login
                                ? tr('Sign in to continue your journey.')
                                : tr('Join SIRAJ in a minute.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.muted)),
                        const SizedBox(height: 22),
                        AnimatedSize(
                          duration: Mo.medium,
                          curve: Mo.ease,
                          child: _login
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: TextFormField(
                                    controller: _name,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                        labelText: tr('Full name'),
                                        prefixIcon: const Icon(
                                            Icons.person_outline_rounded)),
                                    validator: (v) => (!_login &&
                                            (v == null || v.trim().length < 2))
                                        ? tr('Please enter your name.')
                                        : null,
                                  ),
                                ),
                        ),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                              labelText: tr('Email'),
                              prefixIcon:
                                  const Icon(Icons.mail_outline_rounded)),
                          validator: (v) => (v == null ||
                                  !v.contains('@') ||
                                  !v.contains('.'))
                              ? tr('Please enter a valid email.')
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _pass,
                          obscureText: _hide,
                          decoration: InputDecoration(
                            labelText: tr('Password'),
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_hide
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _hide = !_hide),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? tr('At least 6 characters.')
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        AnimatedSize(
                          duration: Mo.quick,
                          child: _err == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.error_outline_rounded,
                                            size: 18, color: Colors.redAccent),
                                        const SizedBox(width: 8),
                                        Expanded(
                                            child: Text(_err!,
                                                style: const TextStyle(
                                                    color: Colors.redAccent,
                                                    height: 1.35))),
                                      ]),
                                ),
                        ),
                        if (_login)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                                onPressed: _reset,
                                child: Text(tr('Forgot password?'))),
                          )
                        else
                          const SizedBox(height: 12),
                        GradientButton(
                            label: _login ? tr('Log in') : tr('Create account'),
                            busy: _busy,
                            onTap: _submit),
                        const SizedBox(height: 10),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                  child: Text(
                                      _login
                                          ? tr("Don't have an account?")
                                          : tr('Already have an account?'),
                                      style: TextStyle(color: context.muted))),
                              TextButton(
                                onPressed: () => setState(() {
                                  _login = !_login;
                                  _err = null;
                                }),
                                child: Text(
                                    _login ? tr('Register') : tr('Log in'),
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: t.accentBright)),
                              ),
                            ]),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => const AdminLoginScreen())),
                          icon: Icon(Icons.admin_panel_settings_outlined,
                              size: 18, color: context.muted),
                          label: Text(tr('Admin login'),
                              style: TextStyle(color: context.muted)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 6,
            left: 8,
            right: 8,
            child: Row(children: [
              IconButton.filledTonal(
                tooltip: tr('Back'),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
