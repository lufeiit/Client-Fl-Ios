import 'package:tarn/common/preferences.dart';
import 'package:tarn/views/disclaimer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('VPN privacy notice is acknowledged once and can be reread', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(preferences.rebind);
    await tester.pumpWidget(
      const TestApp(locale: Locale('en'), child: SizedBox.expand()),
    );
    await tester.pumpAndSettle();

    final first = showFirstLaunchVpnPrivacyNotice();
    await tester.pumpAndSettle();
    expect(find.text('VPN Privacy Notice'), findsOneWidget);
    expect(await preferences.getVpnPrivacyNoticeVersion(), 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('VPN Privacy Notice'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await first;
    expect(await preferences.getVpnPrivacyNoticeVersion(), 1);

    await showFirstLaunchVpnPrivacyNotice();
    await tester.pumpAndSettle();
    expect(find.text('VPN Privacy Notice'), findsNothing);

    final reread = showVpnPrivacyNotice();
    await tester.pumpAndSettle();
    expect(find.text('VPN Privacy Notice'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await reread, isTrue);
  });
}
