import 'dart:convert';
import 'dart:io';

typedef Hit = ({String title, String url, String snippet});

String _clean(String html) => html
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&quot;', '"')
    .replaceAll('&#x27;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .trim();

/// Parses the DuckDuckGo HTML results page.
List<Hit> parseResults(String html) {
  final links = RegExp(r'class="result__a" href="([^"]+)"[^>]*>(.*?)</a>',
          dotAll: true)
      .allMatches(html)
      .toList();
  final snippet =
      RegExp(r'class="result__snippet"[^>]*>(.*?)</a>', dotAll: true);
  final hits = <Hit>[];
  for (var i = 0; i < links.length && hits.length < 4; i++) {
    final end = i + 1 < links.length ? links[i + 1].start : html.length;
    final href = Uri.parse('https://duckduckgo.com')
        .resolve(links[i][1]!.replaceAll('&amp;', '&'));
    final url = href.queryParameters['uddg'] ?? href.toString();
    if (url.contains('duckduckgo.com/y.js')) continue; // Advertisement.
    final text = snippet.firstMatch(html.substring(links[i].end, end));
    hits.add((
      title: _clean(links[i][2]!),
      url: url,
      snippet: _clean(text?[1] ?? '')
    ));
  }
  return hits;
}

Future<String> _get(Uri url) async {
  final http = HttpClient()..userAgent = 'OpenBot/0.5';
  try {
    final response = await (await http.getUrl(url)).close();
    if (response.statusCode != 200) throw const HttpException('Search failed');
    return await response.transform(utf8.decoder).join();
  } finally {
    http.close(force: true);
  }
}

/// DuckDuckGo first, Wikipedia if it is blocked or empty. No API key needed.
Future<List<Hit>> searchWeb(String query) async {
  try {
    final hits = parseResults(await _get(
        Uri.https('html.duckduckgo.com', '/html/', {'q': query})));
    if (hits.isNotEmpty) return hits;
  } on IOException {
    // Fall through to Wikipedia.
  }
  final data = jsonDecode(await _get(Uri.https('en.wikipedia.org',
      '/w/api.php', {
    'action': 'query',
    'list': 'search',
    'srsearch': query,
    'srlimit': '4',
    'format': 'json'
  })));
  return [
    for (final r in data['query']['search'] as List)
      (
        title: r['title'] as String,
        url: Uri.https('en.wikipedia.org', '/wiki/${r['title']}').toString(),
        snippet: _clean(r['snippet'] as String)
      )
  ];
}
