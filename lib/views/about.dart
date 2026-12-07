import 'dart:async';

import 'package:tarn/common/common.dart';
import 'package:tarn/enum/enum.dart';
import 'package:tarn/providers/providers.dart';
import 'package:tarn/state.dart';
import 'package:tarn/ui/icons/icons.dart';
import 'package:tarn/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 关于页外链：GPL 要求分发时能拿到对应源码，隐私政策与支持页是上架必填。
const _projectUrl = 'https://github.com/lufeiit/tarn';
const _coreUrl = 'https://github.com/MetaCubeX/mihomo';
const _privacyUrl = 'https://tarn.sudoej2.com/privacy/';
const _supportUrl = 'https://tarn.sudoej2.com/support/';

class AboutView extends ConsumerWidget {
  const AboutView({super.key});

  Future<void> _checkUpdate(BuildContext context, WidgetRef ref) async {
    if (ref.read(loadingProvider(LoadingTag.checkUpdate))) return;
    final commonAction = ref.read(commonActionProvider.notifier);
    final result = await globalState.loadingRun(
      () async => (release: await request.checkForUpdate()),
      title: context.appLocalizations.checkUpdate,
      tag: LoadingTag.checkUpdate,
    );
    if (result == null) return;
    unawaited(
      commonAction.checkUpdateResultHandle(data: result.release, isUser: true),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isLoading =
        !system.isIOS && ref.watch(loadingProvider(LoadingTag.checkUpdate));
    return Scaffold(
      isLoading: isLoading,
      title: appLocalizations.about,
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        children: [
          _AboutHero(
            isCheckingUpdate: isLoading,
            onCheckUpdate: () {
              _checkUpdate(context, ref);
            },
            onEnterDeveloperMode: () {
              ref
                  .read(appSettingProvider.notifier)
                  .update((state) => state.copyWith(developerMode: true));
              dialogs.showBanner(
                appLocalizations.developerModeEnableTip,
                level: BannerLevel.success,
              );
            },
          ),
          const SizedBox(height: 8),
          generateSection(
            title: appLocalizations.more,
            items: [
              _AboutLinkItem(
                glyph: AppGlyphs.code,
                title: appLocalizations.project,
                label: 'github.com/lufeiit/tarn',
                url: _projectUrl,
              ),
              _AboutLinkItem(
                glyph: AppGlyphs.cpu,
                title: appLocalizations.core,
                label: 'github.com/MetaCubeX/mihomo',
                url: _coreUrl,
              ),
              _AboutLinkItem(
                glyph: AppGlyphs.lock,
                title: appLocalizations.vpnPrivacyPolicyLink,
                label: 'tarn.sudoej2.com/privacy',
                url: _privacyUrl,
              ),
              _AboutLinkItem(
                glyph: AppGlyphs.info,
                title: appLocalizations.support,
                label: 'tarn.sudoej2.com/support',
                url: _supportUrl,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  final bool isCheckingUpdate;
  final VoidCallback onCheckUpdate;
  final VoidCallback onEnterDeveloperMode;

  const _AboutHero({
    required this.isCheckingUpdate,
    required this.onCheckUpdate,
    required this.onEnterDeveloperMode,
  });

  static const _logoSize = 96.0;
  static const _logoInset = 14.0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final packageName = globalState.packageInfo.packageName;
    // 按安装包判断品牌：开发包一律 Tarn Dev，商店包 Tarn。
    // 不用 Platform.isIOS —— 测试环境跑在 Linux 上，按包名判断才能在页面测试里覆盖。
    final iosBrand = packageName.isEmpty
        ? null
        : packageName.endsWith('.localdev')
        ? 'Tarn Dev'
        : 'Tarn';
    final logoShape = AppShape.all(AppCorner.fit(_logoSize));
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        children: [
          _DeveloperModeDetector(
            onEnterDeveloperMode: onEnterDeveloperMode,
            child: iosBrand != null
                ? ClipPath(
                    clipper: ShapeBorderClipper(shape: logoShape),
                    child: Image.asset(
                      'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
                      width: _logoSize,
                      height: _logoSize,
                      fit: BoxFit.cover,
                    ),
                  )
                : DecoratedBox(
                    decoration: ShapeDecoration(
                      color: context.raisedSurfaceLevel.colorOf(colorScheme),
                      shape: logoShape,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(_logoInset),
                      child: Image.asset(
                        'assets/images/icon.png',
                        width: _logoSize - _logoInset * 2,
                        height: _logoSize - _logoInset * 2,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          if (iosBrand != null)
            Text(
              iosBrand,
              style: AppTextStyle.title2.of(context, emphasized: true),
            )
          else
            FutureBuilder<ProviderProfile?>(
              future: ProviderStore.current(),
              builder: (context, snapshot) => Text(
                snapshot.data?.name ?? appName,
                style: AppTextStyle.title2.of(context, emphasized: true),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _Pill(
                label: 'v${globalState.packageInfo.version}',
                color: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              _Pill(
                label: 'GPL-3.0',
                color: context.raisedSurfaceLevel.colorOf(colorScheme),
                foregroundColor: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              context.appLocalizations.desc,
              textAlign: TextAlign.center,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant, height: 1.5),
            ),
          ),
          if (!system.isIOS) ...[
            const SizedBox(height: 20),
            TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.sync,
              label: context.appLocalizations.checkUpdate,
              onPressed: isCheckingUpdate ? null : onCheckUpdate,
            ),
          ],
        ],
      ),
    );
  }
}

/// 关于页的外链行：图标、标题、地址，点按用系统浏览器打开。
class _AboutLinkItem extends StatelessWidget {
  const _AboutLinkItem({
    required this.glyph,
    required this.title,
    required this.label,
    required this.url,
  });

  final Glyph glyph;
  final String title;
  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ListItem(
      leading: _LinkBadge(glyph: glyph),
      title: Text(title),
      subtitle: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const GlyphIcon(AppGlyphs.openExternal),
      onTap: () {
        dialogs.openUrl(url);
      },
    );
  }
}

class _LinkBadge extends StatelessWidget {
  final Glyph glyph;

  const _LinkBadge({required this.glyph});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(colorScheme),
        shape: AppShape.md,
      ),
      child: SizedBox.square(
        dimension: 40,
        child: Center(
          child: GlyphIcon(
            glyph,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final Color foregroundColor;

  const _Pill({
    required this.label,
    required this.color,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: AppShape.full),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          style: AppTextStyle.caption1
              .of(context, emphasized: true)
              .copyWith(color: foregroundColor),
        ),
      ),
    );
  }
}

class _DeveloperModeDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback onEnterDeveloperMode;

  const _DeveloperModeDetector({
    required this.child,
    required this.onEnterDeveloperMode,
  });

  @override
  State<_DeveloperModeDetector> createState() => _DeveloperModeDetectorState();
}

class _DeveloperModeDetectorState extends State<_DeveloperModeDetector> {
  int _counter = 0;
  Timer? _timer;

  void _handleTap() {
    _counter++;
    if (_counter >= 5) {
      widget.onEnterDeveloperMode();
      _resetCounter();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 1), _resetCounter);
    }
  }

  void _resetCounter() {
    _counter = 0;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _handleTap, child: widget.child);
  }
}
