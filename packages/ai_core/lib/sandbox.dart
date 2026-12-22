import 'dart:convert';
import 'dart:io';

/// A file-only terminal. It never starts programs and cannot leave [root].
class Sandbox {
  Sandbox(this.root, {this.quota = 100 * 1024 * 1024}) {
    root.createSync(recursive: true);
  }
  final Directory root;
  int quota;
  List<String> cwd = [];

  static const help = 'help, pwd, ls, cd DIR, mkdir DIR, cat FILE, '
      'write FILE TEXT, append FILE TEXT, rm NAME, df';

  int get used => root
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .fold(0, (sum, f) => sum + f.lengthSync());

  List<String> _parts(String path) {
    final out = path.startsWith('/') ? <String>[] : [...cwd];
    for (final p in path.split('/')) {
      if (p.isEmpty || p == '.') continue;
      if (p == '..') {
        if (out.isEmpty) throw const FormatException('Outside the sandbox');
        out.removeLast();
      } else if (p.contains('\\') || p.contains(':')) {
        throw const FormatException('Invalid name');
      } else {
        out.add(p);
      }
    }
    return out;
  }

  String _real(List<String> parts) {
    var path = root.path;
    for (final p in parts) {
      path = '$path/$p';
      if (FileSystemEntity.isLinkSync(path)) {
        throw const FormatException('Links are not allowed');
      }
    }
    return path;
  }

  String run(String line) {
    final words = line.trim().split(' ');
    final cmd = words.first;
    final arg = words.length > 1 ? words[1] : '';
    final text = words.skip(2).join(' ');
    try {
      final parts = _parts(arg);
      final path = _real(parts);
      switch (cmd) {
        case 'help':
          return help;
        case 'pwd':
          return '/${cwd.join('/')}';
        case 'df':
          return '${used ~/ 1024} KB of ${quota ~/ 1048576} MB used';
        case 'ls':
          return Directory(path)
              .listSync(followLinks: false)
              .map((e) => e.uri.pathSegments.where((s) => s.isNotEmpty).last +
                  (e is Directory ? '/' : ''))
              .join('\n');
        case 'cd':
          if (!Directory(path).existsSync()) return 'No such folder';
          cwd = parts;
          return '';
        case 'mkdir':
          Directory(path).createSync();
          return '';
        case 'cat':
          return File(path).readAsStringSync();
        case 'write' || 'append':
          if (used + utf8.encode(text).length > quota) return 'Storage is full';
          File(path).writeAsStringSync('$text\n',
              mode: cmd == 'write' ? FileMode.write : FileMode.append);
          return 'Saved';
        case 'rm':
          if (parts.isEmpty || arg.isEmpty) return 'Choose a file or folder';
          FileSystemEntity.isDirectorySync(path)
              ? Directory(path).deleteSync(recursive: true)
              : File(path).deleteSync();
          return 'Removed';
        default:
          return 'Unknown command. Type help.';
      }
    } on FormatException catch (e) {
      return e.message;
    } on FileSystemException catch (e) {
      return e.osError?.message ?? e.message;
    }
  }
}
