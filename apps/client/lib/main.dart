import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';

import 'agent_page.dart';
import 'auth.dart';
import 'auth_screen.dart';
import 'chat_page.dart';
import 'legal.dart';
import 'local_ai.dart';
import 'ui.dart';
import 'update_card.dart';

void main() => runApp(const OpenBot());

class OpenBot extends StatefulWidget {
  const OpenBot({super.key});

  @override
  State<OpenBot> createState() => _OpenBotState();
}

class _OpenBotState extends State<OpenBot> {
  final nav = GlobalKey<NavigatorState>();
  late final AppLifecycleListener life;
  Session? session;
  bool loading = true;
  int tab = 0;
  String model = '1.7B', status = 'Choose a model and press Start';
  bool starting = false;

  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(onExitRequested: () async {
      stopModel();
      return AppExitResponse.exit;
    });
    restore().then((s) => session = s).catchError((Object _) => null)
        .whenComplete(() => setState(() => loading = false));
  }

  @override
  void dispose() {
    life.dispose();
    super.dispose();
  }

  Future<void> start() async {
    setState(() => starting = true);
    try {
      await startModel(model, (s) => setState(() => status = s));
    } catch (e) {
      status = '$e';
    }
    setState(() => starting = false);
  }

  void leave(Future<void> Function() action) async {
    try {
      await action();
      setState(() {
        session = null;
        tab = 0;
      });
    } catch (e) {
      setState(() => status = '$e');
    }
  }

  Widget page(String title, String body) => ListTile(
        title: Text(title),
        leading: Icon(title.startsWith('Privacy') ? Bx.shield : Bx.doc),
        onTap: () => nav.currentState!
            .push(MaterialPageRoute(builder: (_) => LegalPage(title, body))),
      );

  Widget home(Session s) => Scaffold(
        body: Aurora(
          child: SafeArea(
           child: Center(
            child: ConstrainedBox(
             constraints: const BoxConstraints(maxWidth: 760),
             child: IndexedStack(index: tab, children: [
            ChatPage(s.uid, key: ValueKey(s.uid)),
            AgentPage(s.uid),
            ListView(padding: const EdgeInsets.all(16), children: [
              ListTile(
                leading: Image.asset('assets/icon.png', width: 40),
                title: const Text('Open Bot'),
                subtitle: Text(s.email),
              ),
              if (Platform.isWindows)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      SegmentedButton<String>(
                        segments: [
                          for (final m in models)
                            ButtonSegment(value: m, label: Text('Qwen3 $m')),
                        ],
                        selected: {model},
                        onSelectionChanged: (v) =>
                            setState(() => model = v.first),
                      ),
                      const SizedBox(height: 12),
                      Text(status),
                      const SizedBox(height: 8),
                      starting
                          ? const LinearProgressIndicator()
                          : FilledButton(
                              onPressed: start, child: const Text('Start')),
                    ]),
                  ),
                ),
              const UpdateCard(),
              page('Privacy Policy', privacy),
              page('Terms and Conditions', terms),
              ListTile(
                  leading: const Icon(Bx.out),
                  title: const Text('Sign out'), onTap: () => leave(signOut)),
              ListTile(
                leading: const Icon(Bx.userx),
                title: const Text('Delete account (tap and hold)'),
                onLongPress: () => leave(() => deleteAccount(s)),
              ),
            ]),
          ]),
        ))),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Bx.chat), label: 'Chat'),
            NavigationDestination(icon: Icon(Bx.bot), label: 'Agent'),
            NavigationDestination(icon: Icon(Bx.cog), label: 'Settings'),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: nav,
        title: 'Open Bot',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: loading
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : session == null
                  ? AuthScreen((s) => setState(() => session = s))
                  : home(session!),
        ),
      );
}
