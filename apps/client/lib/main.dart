import 'package:flutter/material.dart';

import 'chat_page.dart';
import 'update_card.dart';

void main() => runApp(const AgentApp());

const ink = Color(0xFF070B18);
const panel = Color(0xFF111831);
const blue = Color(0xFF4C8DFF);
const violet = Color(0xFF9B7BFF);

class AgentApp extends StatelessWidget {
  const AgentApp({super.key});

  @override
  Widget build(BuildContext context) {
    final round = BorderRadius.circular(20);
    return MaterialApp(
      title: 'AI Agent',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          primary: blue,
          secondary: violet,
          surface: ink,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: ink,
        cardTheme: CardThemeData(
          color: panel,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: round),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
              borderRadius: round, borderSide: BorderSide.none),
        ),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: IndexedStack(
                index: index,
                children: const [HomePage(), ChatPage()],
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: panel,
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.blur_on), label: 'Home'),
            NavigationDestination(
                icon: Icon(Icons.forum_outlined), label: 'Chat'),
          ],
        ),
      );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ShaderMask(
          shaderCallback: (r) =>
              const LinearGradient(colors: [blue, violet]).createShader(r),
          child: Text(
            'Your AI,\non your machine.',
            style: text.displaySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.05),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          Theme.of(context).platform == TargetPlatform.android
              ? 'On-device chat for Android is still being built.'
              : 'Chat runs through the model server on this PC.',
        ),
        const SizedBox(height: 24),
        const UpdateCard(),
        const SizedBox(height: 24),
        Text('Coming next', style: text.titleMedium),
        const SizedBox(height: 8),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          Chip(label: Text('Model manager')),
          Chip(label: Text('Agents')),
          Chip(label: Text('Voice')),
          Chip(label: Text('Vision')),
          Chip(label: Text('Remote control')),
        ]),
      ],
    );
  }
}
