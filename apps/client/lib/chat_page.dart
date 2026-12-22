import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_core/ai_core.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'ui.dart';

class ChatPage extends StatefulWidget {
  const ChatPage(this.uid, {super.key});
  final String uid;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final messages = <Map<String, String>>[];
  StreamSubscription<String>? reply;
  String? error;

  Future<File> get history async => File(
      '${(await getApplicationSupportDirectory()).path}/chats_${widget.uid}.json');

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final file = await history;
    if (!await file.exists()) return;
    final saved = jsonDecode(await file.readAsString()) as List;
    if (mounted) {
      setState(() => messages.insertAll(
          0, saved.map((m) => Map<String, String>.from(m as Map))));
    }
  }

  Future<void> save() async =>
      (await history).writeAsString(jsonEncode(messages));

  void clear() {
    stop();
    setState(messages.clear);
    save();
  }

  void send() {
    final text = input.text.trim();
    if (text.isEmpty || reply != null) return;
    input.clear();
    final answer = {'role': 'assistant', 'content': ''};
    setState(() {
      error = null;
      messages.add({'role': 'user', 'content': text});
      reply = LlamaClient().chat(List.of(messages)).listen(
        (token) => setState(
            () => answer['content'] = answer['content']! + token),
        onError: (Object e) => setState(() {
          error = 'Could not get a reply. Is the model server running?\n$e';
          reply = null;
        }),
        onDone: () {
          setState(() => reply = null);
          save();
        },
        cancelOnError: true,
      );
      messages.add(answer);
    });
  }

  void stop() {
    reply?.cancel();
    setState(() => reply = null);
    save();
  }

  @override
  void dispose() {
    reply?.cancel();
    input.dispose();
    super.dispose();
  }

  Widget suggestion(int i, IconData icon, String prompt) => Rise(
        order: i,
        child: Card(
          color: panel,
          child: ListTile(
            leading: Icon(icon, color: violet),
            title: Text(prompt),
            onTap: () {
              input.text = prompt;
              send();
            },
          ),
        ),
      );

  Widget bubble(Map<String, String> m) {
    final mine = m['role'] == 'user';
    return Rise(
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: mine ? gradient : null,
            color: mine ? null : panel,
            borderRadius: BorderRadius.circular(18),
          ),
          child: m['content']!.isEmpty
              ? const TypingDots()
              : SelectableText(m['content']!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        ListTile(
          leading: Image.asset('assets/icon.png', width: 36),
          title: const Text('Open Bot'),
          subtitle: Text(Platform.isAndroid
              ? 'Phone AI is not available yet'
              : 'Start a model in Settings'),
          trailing: IconButton(
              tooltip: 'Clear chat',
              onPressed: clear,
              icon: const Icon(Bx.trash)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: messages.isEmpty
                ? [
                    suggestion(0, Bx.bulb, 'Give me an idea for today'),
                    suggestion(1, Bx.code, 'Explain a Python loop'),
                    suggestion(2, Bx.pen, 'Write a short email'),
                  ]
                : [for (final m in messages) bubble(m)],
          ),
        ),
        if (error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(error!)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: input,
                onSubmitted: (_) => send(),
                decoration:
                    const InputDecoration(hintText: 'Message Open Bot'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: reply == null ? 'Send' : 'Stop',
              onPressed: reply == null ? send : stop,
              icon: Icon(reply == null ? Bx.send : Bx.stop),
            ),
          ]),
        ),
      ]);
}
