import 'dart:io';

import 'package:flutter/material.dart';

import 'auth.dart';
import 'legal.dart';
import 'ui.dart';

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
  bool hidden = true;
  Unverified? pending;
  String message = '';

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await action();
    } on Unverified catch (u) {
      pending = u;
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
        if (name.text.trim().isEmpty) throw Exception('Enter your name.');
        final token = await signUp(name.text.trim(), mail, password.text);
        pending = Unverified(mail, token);
        creating = false;
        await sendVerification(token);
        message = 'Verification link sent.';
      });

  Widget link(String title, String body) => TextButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => LegalPage(title, body))),
        child: Text(title),
      );

  Widget field(TextEditingController c, String label, IconData icon,
          {bool secret = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          controller: c,
          obscureText: secret && hidden,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixIcon: secret
                ? IconButton(
                    icon: Icon(hidden ? Bx.show : Bx.hide),
                    onPressed: () => setState(() => hidden = !hidden))
                : null,
          ),
        ),
      );

  List<Widget> verifyPanel(Unverified u) => [
        const Icon(Bx.mail, size: 56, color: violet),
        const SizedBox(height: 12),
        Text(
          'Verify ${u.email}\nOpen the link we emailed you. Check Spam too.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        GradientButton(
            'I have verified',
            busy
                ? null
                : () => run(() async => widget
                    .onSignedIn(await signIn(u.email, password.text)))),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Bx.refresh),
          label: const Text('Resend link'),
          onPressed: busy
              ? null
              : () => run(() async {
                    await sendVerification(u.token);
                    message = 'Verification link sent.';
                  }),
        ),
        TextButton(
          onPressed: () => setState(() {
            pending = null;
            message = '';
          }),
          child: const Text('Back to sign in'),
        ),
      ];

  List<Widget> form() => [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Sign in')),
            ButtonSegment(value: true, label: Text('Sign up')),
          ],
          selected: {creating},
          onSelectionChanged: (v) => setState(() {
            creating = v.first;
            message = '';
          }),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: creating ? field(name, 'Name', Bx.user) : const SizedBox(),
        ),
        field(email, 'Email', Bx.mail),
        field(password, 'Password', Bx.lock, secret: true),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: accepted,
          onChanged: (v) => setState(() => accepted = v!),
          title: const Text('I accept the policy and terms'),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        GradientButton(
            creating ? 'Create account' : 'Sign in', busy ? null : submit),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Bx.google),
          label: const Text('Continue with Google'),
          onPressed: busy
              ? null
              : () => run(() async {
                    if (!accepted) {
                      throw Exception('Accept the terms to continue.');
                    }
                    widget.onSignedIn(await signInWithGoogle());
                  }),
        ),
        if (!creating)
          TextButton(
            onPressed: () => run(() async {
              await resetPassword(email.text.trim());
              message = 'Password reset email sent.';
            }),
            child: const Text('Forgot password'),
          ),
        Wrap(alignment: WrapAlignment.center, children: [
          link('Privacy Policy', privacy),
          link('Terms and Conditions', terms),
        ]),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Aurora(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Rise(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                            child: Image.asset('assets/icon.png', width: 84)),
                        const SizedBox(height: 8),
                        Text('Open Bot',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 20),
                        ...pending == null ? form() : verifyPanel(pending!),
                        if (busy) const Center(child: TypingDots()),
                        if (message.isNotEmpty)
                          Text(message, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
