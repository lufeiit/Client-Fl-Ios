import 'dart:convert';

import 'package:tarn/common/constant.dart';
import 'package:tarn/common/ios_local_proxies.dart';
import 'package:tarn/common/task.dart';
import 'package:tarn/enum/enum.dart';
import 'package:tarn/models/models.dart';
import 'package:tarn/providers/app.dart';
import 'package:tarn/providers/config.dart';
import 'package:tarn/providers/database.dart';
import 'package:tarn/providers/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/test_profiles.dart';

const _profile = '''
proxies: [{name: Node, type: socks5, server: example.com, port: 1080}]
proxy-groups: [{name: Default, type: select, proxies: [Node]}]
rules: ['MATCH,Default']
lfexp-simple-proxy-groups: [{name: Default, type: select, proxies: [Node]}]
lfexp-simple-rules: ['MATCH,Default']
lfexp-split-proxy-groups:
  - {name: Default, type: select, proxies: [Node]}
  - {name: Video, type: select, proxies: [Node]}
lfexp-split-rules: ['RULE-SET,video,Video', 'MATCH,Default']
lfexp-split-rule-providers:
  video: {type: http, behavior: classical, url: 'https://example.com/video.yaml', mirrors: ['https://mirror.example.com']}
''';

void main() {
  tearDown(() => IosLocalProxies.register());

  test('first offline read shows split groups without starting the core', () {
    final data = IosLocalProxies.proxiesDataFromYamlString(_profile)!;
    expect(data.all, containsAll(['Default', 'Video']));
    expect(data.proxies[GroupName.GLOBAL.name]['hidden'], isTrue);
  });

  test('group refresh preserves delay lookup across iOS snapshots', () async {
    const fallbackUrl = 'https://www.gstatic.com/generate_204';
    const customUrl = 'https://example.com/custom';
    const providerUrl = 'https://example.com/provider';
    const source =
        '''
proxies:
  - {name: Node, type: socks5, server: example.com, port: 1080}
  - {name: Other, type: socks5, server: example.com, port: 1081}
proxy-providers:
  Provider: {health-check: {url: '$providerUrl'}}
proxy-groups:
  - {name: Auto, type: url-test, proxies: [Node, Other]}
  - {name: Select, type: select, proxies: [Node]}
  - {name: ExplicitGstatic, type: select, proxies: [Node], url: '$fallbackUrl'}
  - {name: Custom, type: fallback, proxies: [Node], url: '$customUrl'}
  - {name: Inherited, type: load-balance, proxies: [Node], use: [Provider]}
''';
    final offline = IosLocalProxies.proxiesDataFromYamlString(source)!;
    final live = offline.copyWith(
      proxies: {
        ...offline.proxies,
        for (final entry in {
          'Auto': fallbackUrl,
          'Select': '',
          'ExplicitGstatic': '',
          'Custom': customUrl,
          'Inherited': providerUrl,
        }.entries)
          entry.key: <String, dynamic>{
            ...offline.proxies[entry.key] as Map<String, dynamic>,
            'testUrl': entry.value,
          },
      },
    );
    final container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(TestProfiles.new)],
    );
    addTearDown(container.dispose);
    container.read(patchClashConfigProvider.notifier).value =
        const PatchClashConfig(testUrl: defaultTestUrl);
    Future<void> refresh(ProxiesData data) async {
      container.read(groupsProvider.notifier).value = await buildGroups(
        ComputeGroupsState(
          proxiesData: data,
          sortType: ProxiesSortType.none,
          delayMap: const {},
          selectedMap: const {},
          defaultTestUrl: defaultTestUrl,
        ),
      );
    }

    int? delayFor(String groupName, [String node = 'Node']) {
      final group = container.read(groupsProvider).getGroup(groupName)!;
      return container.read(
        delayProvider(proxyName: node, testUrl: group.testUrl),
      );
    }

    await refresh(offline);
    final groups = container.read(groupsProvider);
    final expected = {
      'Auto': 42,
      'Select': 42,
      'ExplicitGstatic': 51,
      'Custom': 66,
      'Inherited': 77,
    };
    container.read(delayDataSourceProvider.notifier).setDelays([
      for (final entry in expected.entries)
        Delay(
          name: 'Node',
          url: container.read(
            realTestUrlProvider(groups.getGroup(entry.key)!.testUrl),
          ),
          value: entry.value,
        ),
    ]);
    final aligned = await IosLocalProxies.alignKernelTestUrls(
      live,
      readLocal: () async => offline,
    );
    expect(offline.proxies['Auto']['testUrl'], '');
    for (final snapshot in [offline, aligned, offline]) {
      await refresh(snapshot);
      for (final entry in expected.entries) {
        expect(delayFor(entry.key), entry.value, reason: entry.key);
      }
      expect(delayFor('Auto', 'Other'), isNull);
    }
  });

  test('core receives matching groups, rules and rule providers', () {
    final split = jsonDecode(
      IosLocalProxies.prepareKernelContent(_profile, Mode.rule)!,
    ) as Map;
    expect(split['proxy-groups'], hasLength(2));
    expect(split['rules'], ['RULE-SET,video,Video', 'MATCH,Default']);
    expect(split['rule-providers'], contains('video'));
    expect(split['rule-providers']['video']['mirrors'], [
      'https://mirror.example.com',
    ]);
    expect(
      IosLocalProxies.prepareKernelContent(_profile, Mode.global),
      _profile,
    );
    final global = IosLocalProxies.configMapFromYamlString(
      _profile,
      mode: Mode.global,
    )!;
    expect(global['proxy-groups'], hasLength(1));
    expect(global['rules'], ['MATCH,Default']);
    expect(global.containsKey('rule-providers'), isFalse);
  });

  test('an incomplete split set never mixes split groups and simple rules', () {
    final source = _profile.replaceFirst('lfexp-split-rules:', 'unused:');
    final data = IosLocalProxies.proxiesDataFromYamlString(source)!;
    expect(data.all, contains('Default'));
    expect(data.all, isNot(contains('Video')));
    expect(IosLocalProxies.prepareKernelContent(source, Mode.rule), source);
  });

  test('existing LFExp proxies use the local identity without changing other protocols', () {
    const source = '''
proxies:
  - {name: LF, type: lfexp, device-id: old}
  - {name: SS, type: ss}
''';
    final updated = jsonDecode(
      IosLocalProxies.prepareKernelContent(
        source,
        Mode.global,
        deviceId: 'local-id',
        deviceName: 'iOS 26',
      )!,
    ) as Map;
    expect(updated['proxies'][0]['device-id'], 'local-id');
    expect(updated['proxies'][0]['device-name'], 'iOS 26');
    expect(updated['proxies'][1], {'name': 'SS', 'type': 'ss'});
  });

  test('iOS strips the mitm section from kernel content', () {
    const source = '''
proxies: [{name: Node, type: socks5, server: example.com, port: 1080}]
proxy-groups: [{name: Default, type: select, proxies: [Node]}]
mitm:
  enable: true
  hostname: ['example.com']
''';
    final out = IosLocalProxies.prepareKernelContent(source, Mode.global)!;
    expect(out.contains('mitm'), isFalse);
  });

  test('iOS DNS fallback keeps the subscription resolver when present', () {
    final config = <String, dynamic>{
      'dns': {
        'proxy-server-nameserver': ['https://example.com/dns-query'],
      },
    };
    IosLocalProxies.ensureProxyServerNameserver(config);
    expect(config['dns']['proxy-server-nameserver'], [
      'https://example.com/dns-query',
    ]);
    final fallback = <String, dynamic>{};
    IosLocalProxies.ensureProxyServerNameserver(fallback);
    expect(fallback['dns']['proxy-server-nameserver'], isNotEmpty);
  });
}
