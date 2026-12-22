import 'dart:io';

import 'package:flutter/material.dart';

import 'auth.dart';
import 'legal.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen(this.onSignedIn, {super.key});
  final void Function(Session) onSignedIn;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool creating = false, accepted = false, busy = false;
  String message = '';

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await action();
    } catch (e) {
      message = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> submit() => run(() async {
        final mail = email.text.trim();
        if (!creating) {
          widget.onSignedIn(await signIn(mail, password.text));
          return;
        }
        if (!accepted) throw Exception('Accept the terms to continue.');
        await signUp(name.text.trim(), mail, password.text);
        creating = false;
        message = 'Check your email, open the link, then sign in.';
      });

  Widget link(String title, String body) => TextButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => LegalPage(title, body))),
        child: Text(title),
      );

  Widget field(TextEditingController c, String label, {bool hide = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          controller: c,
          obscureText: hide,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: Image.asset('assets/icon.png', width: 96),
                ),
                const SizedBox(height: 12),
                Text('Open Bot',
                    style: Theme.of(context).textTheme.headlineMedium),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: creating ? field(name, 'Name') : const SizedBox(),
                ),
                field(email, 'Email'),
                field(password, 'Password', hide: true),
                CheckboxListTile(
                  value: accepted,
                  onChanged: (v) => setState(() => accepted = v!),
                  title: const Text('I accept the policy and terms'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                Wrap(children: [
                  link('Privacy Policy', privacy),
                  link('Terms and Conditions', terms),
                ]),
                if (message.isNotEmpty) Text(message),
                const SizedBox(height: 12),
                if (busy) const CircularProgressIndicator() else ...[
                  FilledButton(
                    onPressed: submit,
                    child: Text(creating ? 'Sign up' : 'Sign in'),
                  ),
                  if (Platform.isAndroid)
                    OutlinedButton(
                      onPressed: () => run(() async {
                        if (!accepted) {
                          throw Exception('Accept the terms to continue.');
                        }
                        widget.onSignedIn(await signInWithGoogle());
                      }),
                      child: const Text('Continue with Google'),
                    ),
                  TextButton(
                    onPressed: () => setState(() => creating = !creating),
                    child: Text(creating ? 'I have an account' : 'Sign up'),
                  ),
                  if (!creating)
                    TextButton(
                      onPressed: () => run(() async {
                        await resetPassword(email.text.trim());
                        message = 'Password reset email sent.';
                      }),
                      child: const Text('Forgot password'),
                    ),
                ],
              ]),
            ),
          ),
        ),
      );
}
