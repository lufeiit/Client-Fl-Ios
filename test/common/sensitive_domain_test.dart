import 'package:tarn/common/sensitive_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only a non-empty, confirmed LFExp-only profile enables masking', () {
    const lfexp = {'type': 'lfexp'};
    const anytls = {'type': 'anytls'};
    expect(
      SensitiveDomains.isProprietaryOnlyConfig({
        'proxies': [lfexp],
      }),
      isTrue,
    );
    for (final config in <Map<String, dynamic>>[
      {},
      {'proxies': []},
      {
        'proxies': [anytls],
      },
      {
        'proxies': [lfexp, anytls],
      },
      {
        'proxies': [lfexp, {}],
      },
      {
        'proxies': [lfexp],
        'proxy-providers': {'external': {}},
      },
    ]) {
      expect(SensitiveDomains.isProprietaryOnlyConfig(config), isFalse);
    }
  });

  setUp(() {
    SensitiveDomains.setMaskScopeEnabled(true);
    SensitiveDomains.setMaskEnabled(true);
  });

  tearDown(() {
    SensitiveDomains.update(const []);
    SensitiveDomains.updateApiBases(const []);
    SensitiveDomains.setMaskScopeEnabled(true);
    SensitiveDomains.setMaskEnabled(true);
  });

  test('masks API ports with or without a path', () {
    SensitiveDomains.updateApiBases(['https://api.private.example:8443']);
    const origin = 'https://api.private.example:8443';
    const masked = 'https://api.***.example:***';
    expect(SensitiveDomains.maskEndpoint(origin), masked);
    expect(SensitiveDomains.maskAll('failed $origin'), 'failed $masked');
    expect(SensitiveDomains.maskAll('$origin/123?debug=1'), '$masked/***');
    expect(SensitiveDomains.maskEndpoint('$origin/'), '$masked/***');
    const unrelated = 'https://api.private.example.test:8443';
    expect(SensitiveDomains.maskEndpoint(unrelated), unrelated);
    SensitiveDomains.setMaskScopeEnabled(false);
    expect(SensitiveDomains.maskEndpoint(origin), origin);
    expect(SensitiveDomains.maskAll('failed $origin'), 'failed $origin');
  });

  test('inactive scope preserves log text and clears the previous profile', () {
    const host = 'api.private.example';
    const log = 'server: $host:8443 type: anytls';
    SensitiveDomains.update([host], targets: [host]);
    SensitiveDomains.updateApiBases(['https://$host:8443']);
    expect(SensitiveDomains.maskAll(log), isNot(log));
    SensitiveDomains.setMaskScopeEnabled(false);
    expect(SensitiveDomains.maskAll(log), log);
    expect(SensitiveDomains.maskEndpoint('$host:8443'), '$host:8443');
    SensitiveDomains.setMaskScopeEnabled(true);
    expect(SensitiveDomains.maskEndpoint('$host:8443'), '$host:8443');
  });

  test('masks private DoH ports in full URLs and DNS upstream summaries', () {
    const v4 = 'https://192.0.2.10:50101/dns-query';
    const v6 = 'https://[2001:db8::1]:443/dns-query';
    const domain = 'https://doh.private.edge.example:8443/dns-query';
    const public = 'https://223.5.5.5:443/dns-query';
    final entries = SensitiveDomains.extractFromConfig({
      'dns': {
        'proxy-server-nameserver': [v4, v6, domain, public],
      },
    });
    SensitiveDomains.update(entries.domains, targets: entries.targets);

    expect(SensitiveDomains.maskEndpoint(v4), 'https://192.0.***.***:***/***');
    expect(SensitiveDomains.maskEndpoint(v6), 'https://v6:***:***/***');
    expect(
      SensitiveDomains.maskEndpoint('doh.private.edge.example:8443'),
      'doh.***.***.example:***',
    );
    expect(
      SensitiveDomains.maskAll('upstream=$v4'),
      'upstream=https://192.0.***.***:***/***',
    );
    expect(SensitiveDomains.maskEndpoint(public), public);
    SensitiveDomains.setMaskEnabled(false);
    expect(SensitiveDomains.maskEndpoint(v4), v4);
  });
}
