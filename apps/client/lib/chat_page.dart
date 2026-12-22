import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_core/ai_core.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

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

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: clear, child: const Text('Clear chat')),
          ),
          Expanded(
            child: messages.isEmpty
                ? const Center(child: Text('Ask your local model anything.'))
                : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final m in messages)
                  Align(
                    alignment: m['role'] == 'user'
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      color: m['role'] == 'user'
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: m['content']!.isEmpty
                            ? const SizedBox(
                                width: 48, child: LinearProgressIndicator())
                            : SelectableText(m['content']!),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (error != null) Text(error!),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: input,
                  onSubmitted: (_) => send(),
                  decoration: const InputDecoration(hintText: 'Message'),
                ),
              ),
              IconButton(
                tooltip: reply == null ? 'Send' : 'Stop',
                onPressed: reply == null ? send : stop,
                icon: Icon(reply == null ? Icons.send : Icons.stop),
              ),
            ]),
          ),
        ]),
      );
}
