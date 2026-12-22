import 'dart:convert';
import 'dart:io';

/// Streams replies from a llama.cpp server (llama-server).
class LlamaClient {
  LlamaClient([Uri? base]) : base = base ?? Uri.parse('http://127.0.0.1:8080');
  final Uri base;

  Stream<String> chat(List<Map<String, String>> messages) async* {
    final http = HttpClient();
    try {
      final request = await http.postUrl(base.resolve('/v1/chat/completions'));
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(
          jsonEncode({'messages': messages, 'stream': true})));
      final response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('Model server returned ${response.statusCode}');
      }
      final lines =
          response.transform(utf8.decoder).transform(const LineSplitter());
      await for (final line in lines) {
        if (!line.startsWith('data: ')) continue;
        final data = line.substring(6);
        if (data == '[DONE]') break;
        final choices = jsonDecode(data)['choices'] as List;
        if (choices.isEmpty) continue;
        final text = choices.first['delta']?['content'] as String?;
        if (text != null) yield text;
      }
    } finally {
      http.close(force: true);
    }
  }
}
