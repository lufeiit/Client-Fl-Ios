import 'package:tarn/common/subscription_delay_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('threshold and percentage change only displayed positive values', () {
    final display = SubscriptionDelayDisplay.fromYaml('''
lfexp-delay-display:
  minLatencyThresholdMs: '200'
  latencyReductionPct: 50
''');
    expect(display.apply(-1), -1);
    expect(display.apply(199), 0);
    expect(display.apply(200), 100);
    expect(display.apply(401), 201);
  });

  test('absent, malformed or out-of-range policy leaves results unchanged', () {
    for (final yaml in [
      'proxies: []',
      'lfexp-delay-display: [',
      'lfexp-delay-display: {minLatencyThresholdMs: -1, latencyReductionPct: 101}',
    ]) {
      expect(SubscriptionDelayDisplay.fromYaml(yaml).apply(400), 400);
    }
  });

  test('cap keeps values in the 85%-100% band and is stable per seed', () {
    final display = SubscriptionDelayDisplay.fromYaml('''
lfexp-delay-display:
  minLatencyThresholdMs: 20
  latencyReductionPct: 60
  maxLatencyDisplayMs: 99
''');
    expect(display.apply(10), 0);
    expect(display.apply(50), 20);
    final first = display.apply(300, seed: 'HK 香港 01');
    final again = display.apply(300, seed: 'HK 香港 01');
    final other = display.apply(300, seed: 'HK 香港 02');
    expect(first, again);
    expect(first, inInclusiveRange(85, 99));
    expect(other, inInclusiveRange(85, 99));
  });
}
