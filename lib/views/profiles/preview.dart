import 'package:tarn/common/common.dart';
import 'package:tarn/l10n/lfexp_l10n.dart';
import 'package:tarn/models/profile.dart';
import 'package:tarn/pages/editor.dart';
import 'package:tarn/providers/action.dart';
import 'package:tarn/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PreviewProfileView extends ConsumerWidget {
  final Profile profile;

  const PreviewProfileView({super.key, required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<bool>(
      future: profile.isConfigLocked,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            title: profile.realLabel,
            body: const SizedBox.shrink(),
          );
        }
        // 配置不可见：lfexp 订阅本地只存密文，不给明文预览。
        if (snapshot.data == true) {
          return Scaffold(
            title: profile.realLabel,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.appLocalizations.configHiddenTip,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return EditorPage(
          title: profile.realLabel,
          load: () async => CodeForgeDocument.fromText(
            await ref
                .read(setupActionProvider.notifier)
                .getProfileWithId(profile.id),
          ),
        );
      },
    );
  }
}