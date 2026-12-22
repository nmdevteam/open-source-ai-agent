import 'package:flutter/material.dart';

import 'chat_page.dart';

void main() => runApp(const AgentApp());

const sections = <(String, IconData)>[
  ('Home', Icons.home_outlined),
  ('Chat', Icons.chat_bubble_outline),
  ('Agents', Icons.hub_outlined),
  ('Tasks', Icons.checklist),
  ('Devices', Icons.devices),
  ('Remote Desktop', Icons.desktop_windows_outlined),
  ('Models', Icons.memory),
  ('Voice', Icons.mic_none),
  ('Vision', Icons.visibility_outlined),
  ('Workspace', Icons.folder_outlined),
  ('Memory', Icons.bookmark_border),
  ('Security', Icons.shield_outlined),
  ('Settings', Icons.settings_outlined),
];

class AgentApp extends StatelessWidget {
  const AgentApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AI Agent',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF3D7BFF),
            secondary: const Color(0xFF8B5CF6),
            surface: const Color(0xFF070B18),
            brightness: Brightness.dark,
          ),
        ),
        home: const Shell(),
      );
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
        appBar: AppBar(title: Text(sections[index].$1)),
        drawer: Builder(
          builder: (drawerContext) => NavigationDrawer(
            selectedIndex: index,
            onDestinationSelected: (i) {
              setState(() => index = i);
              Navigator.pop(drawerContext);
            },
            children: [
              for (final (label, icon) in sections)
                NavigationDrawerDestination(
                  icon: Icon(icon),
                  label: Text(label),
                ),
            ],
          ),
        ),
        body: IndexedStack(
          index: index == 1 ? 1 : 0,
          children: [
            Center(
              child: Text('${sections[index].$1} is not implemented yet.'),
            ),
            const ChatPage(),
          ],
        ),
      );
}
