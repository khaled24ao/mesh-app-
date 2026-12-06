import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../app/app_scope.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../screens/chats/dm_chat_screen.dart';

/// Visual Mesh identity / hotspot share sheet + direct peer connect by code.
void showMeshConnectSheet(BuildContext context) {
  final s = S.of(context);
  final identity = AppScope.identityOf(context);
  final nearby = AppScope.nearbyOf(context);
  final pasteCtrl = TextEditingController();

  final payload = <String, dynamic>{
    'userId': identity?.userId ?? '',
    'name': identity?.displayName ?? 'Mesh',
    if (identity?.keys != null)
      'encKey': base64UrlEncode(identity!.keys!.encPublicKey),
    if (nearby?.activeHotspot != null)
      'ssid': nearby!.activeHotspot!.ssid,
    if (nearby?.activeHotspot != null)
      'pass': nearby!.activeHotspot!.passphrase,
  };
  final meshCode = 'mesh://${base64UrlEncode(utf8.encode(jsonEncode(payload)))}';

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheetTop),
      ),
    ),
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: _DeterministicMatrix(seed: identity?.userId ?? 'mesh')),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              icon: const Icon(PhosphorIconsRegular.copy, size: 18),
              label: Text(s.backupCopyHint),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: meshCode));
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: pasteCtrl,
                    style: AppText.micro,
                    decoration: const InputDecoration(hintText: 'mesh://...'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                ElevatedButton(
                  onPressed: () {
                    final raw = pasteCtrl.text.trim();
                    if (!raw.startsWith('mesh://')) return;
                    try {
                      final decoded = jsonDecode(
                        utf8.decode(base64Url.decode(raw.substring(7))),
                      ) as Map<String, dynamic>;
                      final uid = decoded['userId'] as String? ?? '';
                      final name = decoded['name'] as String? ?? 'Mesh';
                      final encB64 = decoded['encKey'] as String?;
                      final encKey = encB64 != null ? base64Url.decode(encB64) : null;
                      if (uid.isEmpty) return;
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DmChatScreen(
                            peerId: uid,
                            peerName: name,
                            peerEncPublicKey: encKey,
                          ),
                        ),
                      );
                    } catch (_) {}
                  },
                  child: Text(s.messageUser),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _DeterministicMatrix extends StatelessWidget {
  const _DeterministicMatrix({required this.seed});

  final String seed;

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0xFFFFFF);
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(12),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        itemCount: 49,
        itemBuilder: (_, i) {
          final bit = ((hash >> (i % 24)) ^ (i * 7)) & 1;
          return ColoredBox(color: bit == 1 ? AppColors.ink : AppColors.paper);
        },
      ),
    );
  }
}
