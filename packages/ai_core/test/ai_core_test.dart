import 'dart:io';

import 'package:ai_core/ai_core.dart';
import 'package:test/test.dart';

void main() {
  test('joins streamed tokens', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      for (final t in ['Hel', 'lo']) {
        request.response
            .write('data: {"choices":[{"delta":{"content":"$t"}}]}\n\n');
      }
      request.response.write('data: [DONE]\n\n');
      await request.response.close();
    });
    final client = LlamaClient(Uri.parse('http://127.0.0.1:${server.port}'));
    final reply = await client.chat([
      {'role': 'user', 'content': 'hi'}
    ]).join();
    expect(reply, 'Hello');
    await server.close();
  });
}
