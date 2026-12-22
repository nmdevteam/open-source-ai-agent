import 'dart:io';

import 'package:flutter/material.dart';

import 'local_ai.dart';
import 'updater.dart';

class UpdateCard extends StatefulWidget {
  const UpdateCard({super.key});

  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<UpdateCard> {
  String status = appVersion.isEmpty ? 'Development build' : 'v$appVersion';
  double? progress;
  File? ready;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    check();
  }

  Future<void> check() async {
    if (appVersion.isEmpty || busy) return;
    setState(() {
      busy = true;
      status = 'Checking for updates';
    });
    try {
      final update = await fetchUpdate((p) {
        if (mounted) {
          setState(() {
            progress = p;
            status = 'Downloading update';
          });
        }
      });
      ready = update?.file;
      status = update == null
          ? 'v$appVersion is up to date'
          : '${update.version} is ready to install';
    } catch (e) {
      status = 'Updates are unavailable right now.';
    }
    if (mounted) {
      setState(() {
        busy = false;
        progress = null;
      });
    }
  }

  Future<void> apply() async {
    try {
      stopModel();
      await install(ready!);
    } catch (e) {
      if (mounted) setState(() => status = 'Could not install: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(status),
              if (busy) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: progress),
              ] else if (appVersion.isNotEmpty) ...[
                const SizedBox(height: 8),
                ready == null
                    ? TextButton(
                        onPressed: check, child: const Text('Check again'))
                    : FilledButton(
                        onPressed: apply, child: const Text('Install update')),
              ],
            ],
          ),
        ),
      );
}
