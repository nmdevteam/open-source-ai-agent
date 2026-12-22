import 'dart:convert';
import 'dart:io';

/// Streams replies from a llama.cpp server (llama-server).
class LlamaClient {
  LlamaClient([Uri? base]) : base = base ?? Uri.parse('http://127.0.0.1:8080');
  final Uri base;

  Stream<String> chat(List<Map<String, String>> messages) async* {
    final http = HttpClient();
    var thinking = false;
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
        final delta = choices.first['delta'];
        final thought = delta?['reasoning_content'] as String?;
        final text = delta?['content'] as String?;
        if (thought != null && thought.isNotEmpty) {
          yield thinking ? thought : '<think>$thought';
          thinking = true;
        }
        if (text != null && text.isNotEmpty) {
          yield thinking ? '</think>$text' : text;
          thinking = false;
        }
      }
    } finally {
      http.close(force: true);
    }
  }
}

/// Separates model reasoning from the visible answer.
({String thinking, String answer}) splitReply(String raw) {
  final end = raw.lastIndexOf('</think>');
  if (end >= 0) {
    return (
      thinking: raw.substring(0, end).replaceAll('<think>', '').trim(),
      answer: raw.substring(end + 8).trim()
    );
  }
  if (raw.startsWith('<think>')) {
    return (thinking: raw.substring(7).trim(), answer: '');
  }
  return (thinking: '', answer: raw);
}
