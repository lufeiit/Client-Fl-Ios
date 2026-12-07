import 'package:tarn/common/link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('配置码解析', () {
    test('clash://install-config 带 url/name/key', () {
      final target = installConfigTarget(Uri.parse(
        'clash://install-config?url=https%3A%2F%2Fexample.com%2Fsub%3Ftoken%3Dabc'
        '&name=%E8%B7%AF%E9%A3%9E%E4%BA%91&key=deadbeef',
      ));
      expect(target?.url, 'https://example.com/sub?token=abc');
      expect(target?.name, '路飞云');
      expect(target?.key, 'deadbeef');
    });

    test('karing://install-config 同样识别，isp 字段忽略', () {
      final target = installConfigTarget(Uri.parse(
        'karing://install-config?url=https%3A%2F%2Fa.example%2Fs'
        '&isp-name=Test&isp-url=https%3A%2F%2Fa.example',
      ));
      expect(target?.url, 'https://a.example/s');
      expect(target?.name, isNull);
      expect(target?.key, isNull);
    });

    test('缺 url 时不认', () {
      expect(installConfigTarget(Uri.parse('clash://install-config?name=x')), isNull);
      expect(installConfigTarget(Uri.parse('clash://other?url=https://a')), isNull);
    });

    // 面板教程与配置码卡片下发的是 lfexp://（协议契约），分发包必须继续认。
    test('lfexp://install-config 带两段码', () {
      final target = installConfigTarget(
        Uri.parse('lfexp://install-config?code=LF.a.b.c'),
      );
      expect(target?.code, 'LF.a.b.c');
      expect(target?.url, '');
    });
  });
}
