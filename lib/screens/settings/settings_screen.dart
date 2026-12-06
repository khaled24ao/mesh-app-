import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/app_scope.dart';
import '../../app/settings_controller.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppScope.settingsOf(context);
    final lang = Localizations.localeOf(context).languageCode;

    final langLabel = switch (settings.locale?.languageCode) {
      'ar' => s.languageArabic,
      'en' => s.languageEnglish,
      _ => s.languageSystem,
    };

    final digitsLabel = switch (settings.digitMode) {
      DigitMode.western => s.digitsWestern,
      DigitMode.arabicIndic => s.digitsArabicIndic,
      DigitMode.followLang => s.digitsFollowLang,
    };

    final textSizeLabel = switch (settings.textScaleIndex) {
      0 => s.textSizeSmall,
      2 => s.textSizeLarge,
      3 => s.textSizeXLarge,
      _ => s.textSizeMedium,
    };

    final networkModeLabel = switch (settings.networkMode) {
      NetworkMode.offlineOnly => s.networkModeOfflineOnly,
      NetworkMode.askWhenInternetAvailable => s.networkModeAsk,
      NetworkMode.useInternetAutomatically => s.networkModeAuto,
    };

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const DirectionalIcon(
                        PhosphorIconsRegular.arrowLeft,
                        size: 24,
                        color: AppColors.paper,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: ScreenTitle(s.settingsTitle)),
                  ],
                ),
              ),
            ),
            // Language & Display
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(s.settingsAppearance, style: AppText.caption),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: AppColors.hairline, width: 1),
                ),
                child: Column(
                  children: [
                    SectionRow(
                      key: const Key('settings_language_row'),
                      title: s.settingsLanguage,
                      subtitle: langLabel,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showLanguageSheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_digits_row'),
                      title: s.settingsDigits,
                      subtitle: digitsLabel,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showDigitsSheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_text_size_row'),
                      title: s.settingsTextSize,
                      subtitle: textSizeLabel,
                      showDivider: false,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showTextSizeSheet(context, settings),
                    ),
                  ],
                ),
              ),
            ),
            // General / Coming soon groups
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(s.networkSection, style: AppText.caption),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: AppColors.hairline, width: 1),
                ),
                child: Column(
                  children: [
                    SectionRow(
                      key: const Key('settings_network_mode_row'),
                      title: s.networkModeTitle,
                      subtitle: networkModeLabel,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showNetworkModeSheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_mobile_data_row'),
                      title: s.allowMobileDataTitle,
                      trailing: Switch.adaptive(
                        value: settings.allowMobileData,
                        activeThumbColor: AppColors.accent,
                        onChanged: settings.setAllowMobileData,
                      ),
                    ),
                    SectionRow(
                      key: const Key('settings_share_nearby_row'),
                      title: s.shareWithNearbyTitle,
                      trailing: Switch.adaptive(
                        value: settings.shareWithNearby,
                        activeThumbColor: AppColors.accent,
                        onChanged: settings.setShareWithNearby,
                      ),
                    ),
                    SectionRow(
                      key: const Key('settings_notifications_row'),
                      title: s.settingsNotifications,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showNotificationsSheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_privacy_row'),
                      title: s.settingsPrivacy,
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showPrivacySecuritySheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_storage_row'),
                      title: s.settingsStorage,
                      subtitle: '${settings.cacheLimitMb} MB',
                      trailing: const DirectionalIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onTap: () => _showStorageSheet(context, settings),
                    ),
                    SectionRow(
                      key: const Key('settings_about_row'),
                      title: s.settingsAbout,
                      subtitle: applyDigits(
                        '${s.appName} v1.0.0',
                        digitMode: settings.digitMode,
                        languageCode: lang,
                      ),
                      showDivider: false,
                      onTap: () => _showRelayAboutSheet(context, settings),
                    ),
                  ],
                ),
              ),
            ),
            // Danger zone
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: AppColors.hairline, width: 1),
                  ),
                  child: SectionRow(
                    key: const Key('settings_delete_all_row'),
                    title: s.settingsDeleteAll,
                    showDivider: false,
                    trailing: const Icon(
                      PhosphorIconsRegular.trash,
                      size: 20,
                      color: AppColors.alert,
                    ),
                    onTap: () => _confirmDeleteAll(context, settings),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        final current = settings.locale?.languageCode ?? '';
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              _OptionTile(
                title: s.languageSystem,
                selected: current.isEmpty,
                onTap: () {
                  settings.setLocale(null);
                  Navigator.pop(ctx);
                },
              ),
              _OptionTile(
                title: s.languageArabic,
                selected: current == 'ar',
                onTap: () {
                  settings.setLocale('ar');
                  Navigator.pop(ctx);
                },
              ),
              _OptionTile(
                title: s.languageEnglish,
                selected: current == 'en',
                onTap: () {
                  settings.setLocale('en');
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  void _showDigitsSheet(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              _OptionTile(
                title: s.digitsWestern,
                selected: settings.digitMode == DigitMode.western,
                onTap: () {
                  settings.setDigitMode(DigitMode.western);
                  Navigator.pop(ctx);
                },
              ),
              _OptionTile(
                title: s.digitsArabicIndic,
                selected: settings.digitMode == DigitMode.arabicIndic,
                onTap: () {
                  settings.setDigitMode(DigitMode.arabicIndic);
                  Navigator.pop(ctx);
                },
              ),
              _OptionTile(
                title: s.digitsFollowLang,
                selected: settings.digitMode == DigitMode.followLang,
                onTap: () {
                  settings.setDigitMode(DigitMode.followLang);
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  void _showTextSizeSheet(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    final labels = [
      s.textSizeSmall,
      s.textSizeMedium,
      s.textSizeLarge,
      s.textSizeXLarge,
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < labels.length; i++)
                _OptionTile(
                  title: labels[i],
                  selected: settings.textScaleIndex == i,
                  onTap: () {
                    settings.setTextScale(i);
                    Navigator.pop(ctx);
                  },
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  void _showNetworkModeSheet(
    BuildContext context,
    SettingsController settings,
  ) {
    final s = S.of(context);
    final options = [
      (NetworkMode.offlineOnly, s.networkModeOfflineOnly),
      (NetworkMode.askWhenInternetAvailable, s.networkModeAsk),
      (NetworkMode.useInternetAutomatically, s.networkModeAuto),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              for (final (mode, label) in options)
                _OptionTile(
                  title: label,
                  selected: settings.networkMode == mode,
                  onTap: () {
                    settings.setNetworkMode(mode);
                    Navigator.pop(ctx);
                  },
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(
    BuildContext context,
    SettingsController settings,
  ) {
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              SwitchListTile.adaptive(
                title: Text(s.notifyDmsTitle, style: AppText.body),
                value: settings.notifyDms,
                activeThumbColor: AppColors.accent,
                onChanged: (v) {
                  settings.setNotifyDms(v);
                  setSheetState(() {});
                },
              ),
              SwitchListTile.adaptive(
                title: Text(s.notifyNearbyTitle, style: AppText.body),
                value: settings.notifyNearby,
                activeThumbColor: AppColors.accent,
                onChanged: (v) {
                  settings.setNotifyNearby(v);
                  setSheetState(() {});
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacySecuritySheet(
    BuildContext context,
    SettingsController settings,
  ) {
    final s = S.of(context);
    final feed = AppScope.feedOf(context);
    final identity = AppScope.identityOf(context);
    final pinCtrl = TextEditingController();
    final restoreCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final blocked = feed?.blockedIds.toList() ?? const <String>[];
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.appLockTitle, style: AppText.itemTitle),
                    const SizedBox(height: AppSpacing.sm),
                    if (settings.hasAppLock)
                      OutlinedButton(
                        onPressed: () {
                          settings.setAppLockPin(null);
                          setSheetState(() {});
                        },
                        child: Text(s.appLockRemovePin),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: pinCtrl,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              maxLength: 6,
                              style: AppText.body,
                              decoration: InputDecoration(
                                hintText: s.appLockSetPin,
                                counterText: '',
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          ElevatedButton(
                            onPressed: () {
                              if (pinCtrl.text.trim().length >= 4) {
                                settings.setAppLockPin(pinCtrl.text);
                                pinCtrl.clear();
                                setSheetState(() {});
                              }
                            },
                            child: Text(s.profileSave),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(s.backupIdentityTitle, style: AppText.itemTitle),
                    const SizedBox(height: AppSpacing.sm),
                    if (identity != null)
                      OutlinedButton.icon(
                        icon: const Icon(PhosphorIconsRegular.copy, size: 18),
                        label: Text(s.backupCopyHint),
                        onPressed: () async {
                          final token = identity.exportBackupToken();
                          await Clipboard.setData(ClipboardData(text: token));
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(s.backupCopied)),
                            );
                          }
                        },
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: restoreCtrl,
                            style: AppText.micro,
                            decoration: InputDecoration(
                              hintText: s.restoreIdentityHint,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ElevatedButton(
                          onPressed: () async {
                            final ok =
                                await identity?.restoreFromBackupToken(
                                  restoreCtrl.text,
                                  store: AppScope.storeOf(context),
                                ) ??
                                false;
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? s.restoreSuccess : s.restoreFailed,
                                  ),
                                ),
                              );
                              if (ok) restoreCtrl.clear();
                            }
                          },
                          child: Text(s.restoreAction),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(s.blockedUsersTitle, style: AppText.itemTitle),
                    const SizedBox(height: AppSpacing.sm),
                    if (blocked.isEmpty)
                      Text(s.noBlockedUsers, style: AppText.secondary)
                    else
                      ...blocked.map(
                        (uid) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(uid, style: AppText.micro),
                          trailing: TextButton(
                            onPressed: () {
                              feed?.unblockUser(uid);
                              setSheetState(() {});
                            },
                            child: Text(s.unblockUser),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showStorageSheet(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    final feed = AppScope.feedOf(context);
    const limits = [100, 250, 500, 1000];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(s.cacheLimitTitle, style: AppText.itemTitle),
            ),
            for (final mb in limits)
              _OptionTile(
                title: '$mb MB',
                selected: settings.cacheLimitMb == mb,
                onTap: () async {
                  settings.setCacheLimitMb(mb);
                  await AppScope.storeOf(context)
                      ?.enforceCacheLimit(mb * 1024 * 1024);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            if (feed != null)
              ListTile(
                leading: const Icon(
                  PhosphorIconsRegular.trash,
                  color: AppColors.alert,
                ),
                title: Text(
                  s.clearCacheAction,
                  style: AppText.body.copyWith(color: AppColors.alert),
                ),
                onTap: () async {
                  await feed.clearDownloadedCache();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  void _showRelayAboutSheet(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    final identity = AppScope.identityOf(context);
    final relayCtrl = TextEditingController(text: settings.relayUrl);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s.appName} v1.0.0', style: AppText.itemTitle),
              if (identity != null && identity.userId.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(identity.userId, style: AppText.micro),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(s.relayUrlTitle, style: AppText.caption),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: relayCtrl,
                      style: AppText.body,
                      decoration: InputDecoration(hintText: s.relayUrlHint),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ElevatedButton(
                    onPressed: () {
                      settings.setRelayUrl(relayCtrl.text);
                      Navigator.pop(ctx);
                    },
                    child: Text(s.profileSave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAll(BuildContext context, SettingsController settings) {
    final s = S.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(s.settingsDeleteAll, style: AppText.itemTitle),
          content: Text(s.settingsDeleteAllConfirm, style: AppText.secondary),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.settingsCancel, style: AppText.secondaryPaper),
            ),
            TextButton(
              onPressed: () async {
                final store = AppScope.storeOf(context);
                final identity = AppScope.identityOf(context);
                final feed = AppScope.feedOf(context);
                final chats = AppScope.chatsOf(context);
                await store?.clearAll();
                await identity?.resetIdentity();
                await feed?.load();
                await chats?.load();
                await settings.clearAllData();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(
                s.settingsDeleteAllConfirmBtn,
                style: AppText.secondaryPaper.copyWith(color: AppColors.alert),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title, style: AppText.body),
      trailing: selected
          ? const Icon(
              PhosphorIconsFill.checkCircle,
              size: 20,
              color: AppColors.accent,
            )
          : null,
      onTap: onTap,
    );
  }
}
