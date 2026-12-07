import 'l10n.dart';

/// Tarn 自有文案。
///
/// 不写进官方 ARB / gen-l10n 生成物：官方升级时这些文件可以整体覆盖，
/// 我们的文案层不受影响。新增文案都放这里。
extension LfexpLocalizations on AppLocalizations {
  /// lfexp 订阅在磁盘上只存密文，预览/编辑/导出/复制链接/二维码一律拒绝。
  String get configHiddenTip => switch (localeName) {
    'zh' || 'zh_CN' || 'zh_Hans' => '该订阅由服务商管理，配置内容不提供查看与导出。',
    'es' =>
      'Esta suscripción la gestiona el proveedor; su configuración no se muestra.',
    'fr' =>
      "Cet abonnement est géré par le fournisseur ; sa configuration n'est pas affichée.",
    'ja' => 'このサブスクリプションはプロバイダーが管理しており、設定内容は表示されません。',
    'ko' => '이 구독은 공급자가 관리하며 설정 내용은 표시되지 않습니다.',
    'ru' =>
      'Эта подписка управляется провайдером; её конфигурация не отображается.',
    _ =>
      'This subscription is managed by the provider; its configuration is not shown.',
  };
}