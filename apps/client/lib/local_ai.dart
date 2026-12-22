import 'dart:io';

const models = ['0.6B', '1.7B', '4B'];
Process? _server;

void stopModel() => _server?.kill();

/// Windows only: downloads a Qwen3 model once, then runs the bundled server.
Future<void> startModel(String size, void Function(String) status) async {
  final dir = Directory(
      '${Platform.environment['USERPROFILE']}\\PersonalAi\\Models')
    ..createSync(recursive: true);
  final name = 'Qwen_Qwen3-$size-Q4_K_M.gguf';
  final file = File('${dir.path}\\$name');
  if (!file.existsSync()) {
    final http = HttpClient();
    try {
      final res = await (await http.getUrl(Uri.parse(
              'https://huggingface.co/bartowski/Qwen_Qwen3-$size-GGUF/resolve/main/$name')))
          .close();
      if (res.statusCode != 200) throw Exception('Download failed');
      final part = File('${file.path}.part');
      final sink = part.openWrite();
      var got = 0, shown = -1;
      try {
        await sink.addStream(res.map((c) {
          got += c.length;
          final pct = got * 100 ~/ res.contentLength;
          if (pct != shown) status('Downloading ${shown = pct}%');
          return c;
        }));
      } finally {
        await sink.close();
      }
      if (got != res.contentLength) throw Exception('Download incomplete');
      part.renameSync(file.path);
    } finally {
      http.close();
    }
  }
  status('Loading model');
  stopModel();
  final app = File(Platform.resolvedExecutable).parent.path;
  _server = await Process.start('$app\\llama\\llama-server.exe', [
    '-m', file.path, '--host', '127.0.0.1', '--port', '8080', //
    '-c', '4096', '--reasoning-format', 'deepseek',
  ]);
  _server!.stdout.drain<void>();
  _server!.stderr.drain<void>();
  final http = HttpClient();
  try {
    for (var i = 0; i < 120; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      try {
        final r = await (await http
                .getUrl(Uri.parse('http://127.0.0.1:8080/health')))
            .close();
        await r.drain<void>();
        if (r.statusCode == 200) return status('$size is ready');
      } on SocketException {
        // Still starting.
      }
    }
    throw Exception('The model did not start');
  } finally {
    http.close();
  }
}
