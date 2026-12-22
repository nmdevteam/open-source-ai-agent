import 'dart:io';

import 'package:ai_core/ai_core.dart';
import 'package:ai_core/sandbox.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'ui.dart';

class AgentPage extends StatefulWidget {
  const AgentPage(this.uid, {super.key});
  final String uid;

  @override
  State<AgentPage> createState() => _AgentPageState();
}

class _AgentPageState extends State<AgentPage> {
  final input = TextEditingController();
  final log = <String>['Private sandbox. Type help.'];
  List<String> plan = [];
  Sandbox? box;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    getApplicationSupportDirectory().then((d) {
      if (mounted) {
        setState(() => box = Sandbox(Directory('${d.path}/box_${widget.uid}')));
      }
    });
  }

  void run(String command) => setState(() {
        log.add('\$ $command\n${box!.run(command)}');
      });

  Future<void> ask() async {
    final task = input.text.trim();
    if (task.isEmpty || busy) return;
    setState(() => busy = true);
    try {
      final raw = await LlamaClient().chat([
        {
          'role': 'system',
          'content': 'Reply only with commands, one per line, from: '
              '${Sandbox.help}. No explanations.'
        },
        {'role': 'user', 'content': task},
      ]).join();
      final names = Sandbox.help.split(', ').map((c) => c.split(' ').first);
      plan = splitReply(raw)
          .answer
          .split('\n')
          .map((l) => l.trim())
          .where((l) => names.contains(l.split(' ').first))
          .toList();
      if (plan.isEmpty) log.add('The model suggested no usable commands.');
    } catch (_) {
      log.add('Start a model in Settings first (Windows only).');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (box == null) return const Center(child: TypingDots());
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(box!.run('df'))),
          DropdownButton<int>(
            value: box!.quota ~/ 1048576,
            items: [
              for (final mb in [100, 500, 1024])
                DropdownMenuItem(value: mb, child: Text('$mb MB')),
            ],
            onChanged: (mb) => setState(() => box!.quota = mb! * 1048576),
          ),
        ]),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.black, borderRadius: BorderRadius.circular(16)),
            child: SingleChildScrollView(
              reverse: true,
              child: SelectableText(log.join('\n'),
                  style: const TextStyle(fontFamily: 'monospace')),
            ),
          ),
        ),
        if (plan.isNotEmpty)
          Card(
            child: ListTile(
              title: Text(plan.first),
              subtitle: const Text('Agent wants to run this'),
              trailing: Wrap(children: [
                TextButton(
                    onPressed: () => setState(() => plan = []),
                    child: const Text('Reject')),
                FilledButton(
                    onPressed: () => run(plan.removeAt(0)),
                    child: const Text('Run')),
              ]),
            ),
          ),
        if (busy) const TypingDots(),
        const SizedBox(height: 8),
        TextField(
          controller: input,
          onSubmitted: (v) {
            run(v);
            input.clear();
          },
          decoration: InputDecoration(
            hintText: 'Command, or a task for the agent',
            prefixIcon: const Icon(Bx.code),
            suffixIcon: IconButton(
                tooltip: 'Ask agent',
                onPressed: ask,
                icon: const Icon(Bx.bot)),
          ),
        ),
      ]),
    );
  }
}
