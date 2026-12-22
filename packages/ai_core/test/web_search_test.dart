import 'package:ai_core/web_search.dart';
import 'package:test/test.dart';

void main() {
  test('reads title, real link and snippet', () {
    final hits = parseResults(
        '<a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fdart.dev&amp;rut=1">Dart</a>'
        '<a class="result__snippet" href="x">A <b>language</b></a>');
    expect(hits.single.url, 'https://dart.dev');
    expect(hits.single.snippet, 'A language');
  });
}
