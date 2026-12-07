import 'dart:io';

import 'package:tarn/common/profile_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('profile_cipher_');
  });

  tearDown(() async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });

  test('密文（LFPROF2! 头）判为不可见', () async {
    final file = File('${dir.path}/enc.yaml');
    await file.writeAsBytes([
      0x4c, 0x46, 0x50, 0x52, 0x4f, 0x46, 0x32, 0x21, // LFPROF2!
      ...List<int>.filled(12, 0), // nonce
      ...List<int>.filled(16, 0), // tag
    ]);
    expect(await ProfileContentCipher.isEncrypted(file), isTrue);
  });

  test('明文 YAML 判为可查看（混合订阅不能被误锁）', () async {
    final file = File('${dir.path}/plain.yaml');
    await file.writeAsString('proxies:\n  - name: a\n    type: ss\n');
    expect(await ProfileContentCipher.isEncrypted(file), isFalse);
  });

  test('文件不存在 / 过短都按明文处理', () async {
    expect(
      await ProfileContentCipher.isEncrypted(File('${dir.path}/none.yaml')),
      isFalse,
    );
    final short = File('${dir.path}/short.yaml');
    await short.writeAsString('LFPROF2!');
    expect(await ProfileContentCipher.isEncrypted(short), isFalse);
  });
}
