import 'dart:io';

import 'package:ai_core/ai_core.dart';
import 'package:ai_core/sandbox.dart';
import 'package:test/test.dart';

void main() {
  test('stays inside the box and respects the quota', () {
    final dir = Directory.systemTemp.createTempSync();
    final box = Sandbox(dir, quota: 10);
    expect(box.run('cat ../x'), 'Outside the sandbox');
    expect(box.run('cat C:/x'), 'Invalid name');
    expect(box.run('write a.txt hi'), 'Saved');
    expect(box.run('cat a.txt'), 'hi\n');
    expect(box.run('write b.txt this is too long'), 'Storage is full');
    dir.deleteSync(recursive: true);
  });

  test('separates thinking from the answer', () {
    expect(splitReply('plan</think>Hello').answer, 'Hello');
    expect(splitReply('<think>plan').answer, '');
  });
}
