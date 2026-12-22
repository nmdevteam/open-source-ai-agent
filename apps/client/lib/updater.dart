import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

const appVersion = String.fromEnvironment('APP_VERSION');
const _releases =
    'https://api.github.com/repos/nmdevteam/open-source-ai-agent/releases?per_page=10';

bool isNewer(String candidate, String current) {
  List<int> parts(String v) => v
      .replaceFirst('v', '')
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final a = parts(candidate), b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

String get assetName {
  if (Platform.isWindows) return 'OpenSourceAI-Agent-Setup-x64.msi';
  final abi = switch (Abi.current()) {
    Abi.androidArm => 'armeabi-v7a',
    Abi.androidX64 => 'x86_64',
    _ => 'arm64-v8a',
  };
  return 'app-$abi-release.apk';
}

Future<HttpClientResponse> _get(HttpClient http, String url) async {
  final response = await (await http.getUrl(Uri.parse(url))).close();
  if (response.statusCode != 200) {
    throw HttpException('GitHub returned ${response.statusCode}');
  }
  return response;
}

/// Downloads and verifies a newer release. Returns null if up to date.
Future<({String version, File file})?> fetchUpdate(
    void Function(double) onProgress) async {
  final http = HttpClient();
  try {
    final list = jsonDecode(await (await _get(http, _releases))
        .transform(utf8.decoder)
        .join()) as List;
    final release = list.where((r) => r['draft'] == false).firstOrNull;
    if (release == null) return null;
    final version = release['tag_name'] as String;
    if (!isNewer(version, appVersion)) return null;
    String url(String name) => (release['assets'] as List)
            .firstWhere((a) => a['name'] == name)['browser_download_url']
        as String;
    final sums = await (await _get(http, url('SHA256SUMS.txt')))
        .transform(utf8.decoder)
        .join();
    final expected = sums
        .split('\n')
        .firstWhere((l) => l.trim().endsWith(assetName))
        .split(' ')
        .first;
    final file = File('${(await getTemporaryDirectory()).path}/$assetName');
    final response = await _get(http, url(assetName));
    final sink = file.openWrite();
    var received = 0;
    try {
      await sink.addStream(response.map((chunk) {
        received += chunk.length;
        if (response.contentLength > 0) {
          onProgress(received / response.contentLength);
        }
        return chunk;
      }));
    } finally {
      await sink.close();
    }
    final actual = (await sha256.bind(file.openRead()).first).toString();
    if (actual != expected) {
      await file.delete();
      throw const FormatException('Downloaded file failed verification');
    }
    return (version: version, file: file);
  } finally {
    http.close(force: true);
  }
}

Future<void> install(File file) async {
  if (Platform.isWindows) {
    await Process.start('msiexec', ['/i', file.absolute.path],
        mode: ProcessStartMode.detached);
    exit(0);
  }
  final result = await OpenFilex.open(file.path);
  if (result.type != ResultType.done) throw Exception(result.message);
}
