import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/app_scope.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import 'avatar.dart';

/// Real share sheet: forward a post/reel to a synced peer via encrypted DM
/// or copy its text to the clipboard.
void showSharePostSheet(
  BuildContext context, {
  required String author,
  required String caption,
}) {
  final s = S.of(context);
  final feed = AppScope.feedOf(context);
  final chats = AppScope.chatsOf(context);
  final identity = AppScope.identityOf(context);
  final profiles = feed?.allProfiles ?? const [];

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheetTop),
      ),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                PhosphorIconsRegular.copy,
                color: AppColors.accent,
              ),
              title: Text(s.backupCopyHint, style: AppText.listTitle),
              subtitle: Text(
                caption.isNotEmpty ? caption : author,
                style: AppText.micro,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () async {
                await Clipboard.setData(
                  ClipboardData(text: '$author: $caption'),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            if (profiles.isNotEmpty && chats != null && identity?.keys != null)
              ...profiles.take(5).map(
                (u) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Avatar(name: u.displayName, size: 36),
                  title: Text(u.displayName, style: AppText.body),
                  trailing: const Icon(
                    PhosphorIconsRegular.paperPlaneRight,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  onTap: () async {
                    await chats.sendDm(
                      peerId: u.userId,
                      peerEncPublicKey: identity!.keys!.encPublicKey,
                      text: '$author: $caption',
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
