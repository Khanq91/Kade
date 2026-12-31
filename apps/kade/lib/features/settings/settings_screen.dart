import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/android_interface.dart';
import '../../core/breakpoints.dart';
import '../../core/env.dart';
import '../../core/effects/kade_feedback.dart';
import '../../core/formats.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_palette.dart';
import '../../core/theme/kade_theme.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/google_calendar_provider.dart';
import '../../data/models/sync_envelope.dart';
import '../../data/remote/remote_config.dart';
import '../../data/remote/remote_config_provider.dart';
import '../../data/settings_provider.dart';
import '../../data/sync/auth_provider.dart';
import '../../data/sync/google_auth.dart';
import '../../data/sync/sync_provider.dart';
import '../../data/user_events_provider.dart';
import '../../platform/file_io.dart';
import '../../platform/sign_in_button.dart';
import 'google_calendar_sheet.dart';
import 'reminder_settings.dart';
import 'theme_screen.dart';

/// Màn Cài đặt (plan §5.1): Sự kiện của tôi, Đồng bộ Google (bước 11), Sao
/// lưu (bước 9), khối "Lịch nghỉ bù theo năm" + nút Kiểm tra cập nhật (bước 5).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(remoteConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.settingsTitle)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${Strings.loadError}: $e')),
        data: (s) => _RemoteConfigSection(state: s),
      ),
    );
  }
}

class _RemoteConfigSection extends ConsumerWidget {
  const _RemoteConfigSection({required this.state});

  final RemoteConfigState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final android = ref.watch(androidInterfaceProvider);
    final years = state.overrides.years.keys.toList()..sort();
    final colors = Theme.of(context).extension<KadeColors>()!;
    final selected = ref.watch(themeIdProvider);
    final darkOverride = ref.watch(darkModeProvider);
    final graphicsMode = ref.watch(graphicsModeProvider);
    final mode = darkOverride == null
        ? Strings.themeSystem
        : darkOverride
        ? Strings.themeDark
        : Strings.themeLight;
    final graphics = graphicsMode == GraphicsMode.fancy
        ? Strings.graphicsFancy
        : Strings.graphicsNormal;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + compactNavigationScrollPadding(context),
          ),
          children: [
            _SettingsCard(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.ac1,
                    child: Icon(Icons.palette_outlined, color: colors.acT),
                  ),
                  title: const Text(Strings.themeTitle),
                  subtitle: Text(
                    '${kadePaletteById(selected).name} · $mode · $graphics',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    if (android) {
                      context.push('/settings/appearance');
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ThemeScreen(),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.b1,
                    child: Icon(Icons.event_note_outlined, color: colors.bT),
                  ),
                  title: const Text(Strings.myEvents),
                  subtitle: const Text(Strings.myEventsHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/events'),
                ),
                if (android) ...[
                  ListTile(
                    key: const ValueKey('settings-widget-tile'),
                    leading: CircleAvatar(
                      backgroundColor: colors.ac1,
                      child: Icon(Icons.widgets_outlined, color: colors.acT),
                    ),
                    title: const Text(Strings.widgetSettingsTitle),
                    subtitle: const Text(Strings.widgetSettingsHint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/widget'),
                  ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.ac1,
                      child: Icon(Icons.storage_outlined, color: colors.acT),
                    ),
                    title: const Text(Strings.dataSyncTitle),
                    subtitle: const Text(Strings.dataSyncHint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/data'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            // Nhắc nhở chỉ có trên Android (plan §4.6: web không nhắc).
            if (!android) ...[
              if (!ref.watch(platformIsWebProvider)) ...[
                const _SettingsCard(children: [ReminderSettings()]),
                const SizedBox(height: 8),
              ],
              const _SettingsCard(children: [_SyncSection()]),
              const SizedBox(height: 8),
              if (ref.watch(enableGoogleCalendarProvider)) ...[
                const _SettingsCard(children: [_GoogleCalendarSection()]),
                const SizedBox(height: 8),
              ],
              const _SettingsCard(children: [_BackupSection()]),
              const SizedBox(height: 8),
            ],
            _SettingsCard(
              children: [
                const ListTile(
                  title: Text(Strings.remoteConfigSection),
                  subtitle: Text(Strings.remoteConfigHint),
                ),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: const Text(Strings.sourceLabel),
                  subtitle: Text(_sourceText(state.source)),
                ),
                ListTile(
                  leading: const Icon(Icons.tag),
                  title: const Text(Strings.versionLabel),
                  subtitle: Text('${state.overrides.version}'),
                ),
                ListTile(
                  leading: const Icon(Icons.edit_calendar_outlined),
                  title: const Text(Strings.updatedAtLabel),
                  subtitle: Text(
                    state.overrides.updatedAt == null
                        ? Strings.unknown
                        : formatDateTime(state.overrides.updatedAt!),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.sync_outlined),
                  title: const Text(Strings.fetchedAtLabel),
                  subtitle: Text(
                    state.fetchedAt == null
                        ? Strings.never
                        : formatDateTime(state.fetchedAt!),
                  ),
                ),
                if (!Env.hasConfigUrl)
                  const ListTile(
                    leading: Icon(Icons.warning_amber_outlined),
                    title: Text(Strings.noConfigUrl),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: FilledButton.icon(
                    onPressed: state.checking || !Env.hasConfigUrl
                        ? null
                        : () => _check(context, ref),
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      state.checking ? Strings.checking : Strings.checkUpdates,
                    ),
                  ),
                ),
                if (years.isEmpty)
                  const ListTile(title: Text(Strings.noOverrides))
                else
                  for (final y in years)
                    _YearTile(year: y, data: state.overrides.years[y]!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _check(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(remoteConfigProvider.notifier)
        .checkForUpdates(force: true);
    if (!context.mounted) return;
    showKadeNotice(
      context,
      fetchResultText(result),
      kind: switch (result.outcome) {
        FetchOutcome.updated || FetchOutcome.upToDate => KadeNoticeKind.success,
        FetchOutcome.skipped || FetchOutcome.noUrl => KadeNoticeKind.warning,
        FetchOutcome.failed => KadeNoticeKind.error,
      },
    );
  }
}

class DataSyncScreen extends ConsumerWidget {
  const DataSyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gcalOn = ref.watch(enableGoogleCalendarProvider);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/settings'),
        ),
        title: const Text(Strings.dataSyncTitle),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SettingsCard(children: [_SyncSection()]),
              const SizedBox(height: 8),
              if (gcalOn) ...[
                const _SettingsCard(children: [_GoogleCalendarSection()]),
                const SizedBox(height: 8),
              ],
              const _SettingsCard(children: [_BackupSection()]),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    return Card(
      color: colors.sf,
      elevation: 1,
      shadowColor: colors.sh,
      clipBehavior: Clip.antiAlias,
      child: ListTileTheme(
        data: ListTileThemeData(
          dense: true,
          visualDensity: VisualDensity.compact,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          iconColor: colors.acT,
          titleTextStyle: text.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.tx,
          ),
          subtitleTextStyle: text.bodySmall?.copyWith(color: colors.mu),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// Mục "Đồng bộ Google" (plan §3.10, bước 11–12): đăng nhập + quyền Drive
/// appData + "Đồng bộ ngay". Android: nút của app → `authenticate()` rồi xin
/// quyền luôn. Web: nút GIS (`googleSignInButton`); "Đồng bộ ngay" xin quyền
/// Drive (popup) ngay trong thao tác đó nếu phiên chưa có token.
class _SyncSection extends ConsumerWidget {
  const _SyncSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final sync = ref.watch(syncProvider);
    final user = auth.user;
    final error = auth.error ?? sync.lastError;
    final notifier = ref.read(authProvider.notifier);
    final busy = auth.busy || sync.running;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          title: Text(Strings.syncSection),
          subtitle: Text(Strings.syncHint),
        ),
        if (!auth.configured)
          const ListTile(
            leading: Icon(Icons.warning_amber_outlined),
            title: Text(Strings.noWebClientId),
          )
        else if (user != null) ...[
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(user.displayName ?? user.email),
            subtitle: Text(user.email),
          ),
          ListTile(
            key: const ValueKey('sync-drive-status'),
            leading: Icon(
              auth.driveGranted
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
            ),
            title: Text(
              auth.driveGranted
                  ? Strings.driveGranted
                  : Strings.driveNotGranted,
            ),
          ),
          ListTile(
            key: const ValueKey('sync-last'),
            leading: const Icon(Icons.history),
            title: Text(
              sync.lastSyncAt == null
                  ? Strings.neverSynced
                  : Strings.lastSync(formatDateTime(sync.lastSyncAt!)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('sync-now'),
                  onPressed: busy ? null : () => _syncNow(context, ref),
                  icon: sync.running
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(sync.running ? Strings.syncing : Strings.syncNow),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('sync-signout'),
                  onPressed: busy ? null : notifier.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text(Strings.signOut),
                ),
                TextButton.icon(
                  key: const ValueKey('sync-delete-remote'),
                  onPressed: busy ? null : () => _deleteRemote(context, ref),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(Strings.deleteRemote),
                ),
              ],
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: auth.busy
                ? const Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text(Strings.signingIn),
                    ],
                  )
                : ref.watch(googleAuthProvider).supportsAuthenticate
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const ValueKey('sync-signin'),
                      onPressed: notifier.signIn,
                      icon: const Icon(Icons.login),
                      label: const Text(Strings.signInGoogle),
                    ),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: googleSignInButton(),
                  ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              error,
              key: const ValueKey('sync-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  /// "Đồng bộ ngay": interactive để web xin quyền Drive ngay trong click này.
  Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final r = await ref.read(syncProvider.notifier).sync(interactive: true);
    if (!context.mounted) return;
    final text = switch (r.outcome) {
      SyncOutcome.synced =>
        r.changedLocal > 0
            ? Strings.syncDoneChanged(r.changedLocal)
            : Strings.syncDone,
      SyncOutcome.noAuth => Strings.syncNoAuth,
      SyncOutcome.busy => Strings.syncBusy,
      SyncOutcome.failed => r.error ?? Strings.syncFailed,
    };
    showKadeNotice(
      context,
      text,
      kind: switch (r.outcome) {
        SyncOutcome.synced => KadeNoticeKind.success,
        SyncOutcome.noAuth || SyncOutcome.busy => KadeNoticeKind.warning,
        SyncOutcome.failed => KadeNoticeKind.error,
      },
    );
  }

  /// "Xóa dữ liệu trên Drive" (plan §3.10): xác nhận → xóa file → đăng xuất.
  Future<void> _deleteRemote(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(Strings.deleteRemoteTitle),
        content: const Text(Strings.deleteRemoteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(Strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(Strings.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(syncProvider.notifier).deleteRemote();
    if (!context.mounted) return;
    showKadeNotice(
      context,
      error ?? Strings.deleteRemoteDone,
      kind: error == null ? KadeNoticeKind.success : KadeNoticeKind.error,
    );
  }
}

/// Card "Google Calendar" tách riêng ngay dưới "Đồng bộ Google" (T5, T8, T9).
/// Ẩn toàn bộ khi `KADE_ENABLE_GCAL == false` (S-T5).
/// Điểm móc 🟡 plan-test-user: thêm callout hướng dẫn vượt "Unverified app" đầu card này.
class _GoogleCalendarSection extends ConsumerWidget {
  const _GoogleCalendarSection();

  static final _permissionsUri = Uri.parse(
    'https://myaccount.google.com/permissions',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final gcal = ref.watch(googleCalendarProvider);
    final showBadge = ref.watch(showGoogleBadgeProvider);
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    final busy = auth.busy || gcal.syncing;

    return Column(
      key: const ValueKey('google-calendar-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          title: Text(Strings.googleCalendarSection),
          subtitle: Text(Strings.googleCalendarHint),
        ),
        if (!auth.configured)
          const ListTile(
            leading: Icon(Icons.warning_amber_outlined),
            title: Text(Strings.noWebClientId),
          )
        else if (!auth.signedIn)
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text(Strings.googleCalendarSignInFirst),
          )
        else ...[
          if (gcal.sessionExpired)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  key: const ValueKey('gcal-expired-pill'),
                  avatar: Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: colors.offT,
                  ),
                  backgroundColor: colors.off,
                  label: Text(
                    Strings.googleCalendarExpired,
                    style: text.labelSmall?.copyWith(
                      color: colors.offT,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: busy ? null : () => _refresh(context, ref),
                ),
              ),
            ),
          if (gcal.enabled) ...[
            ListTile(
              key: const ValueKey('gcal-status'),
              leading: const Icon(Icons.event_available_outlined),
              title: Text(
                Strings.googleCalendarSelectedCount(
                  gcal.selectedCalendarIds.length,
                  gcal.calendars.length,
                ),
              ),
              subtitle: gcal.lastSyncedAt == null
                  ? null
                  : Text(
                      Strings.googleCalendarLastSync(
                        formatDateTime(gcal.lastSyncedAt!),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('gcal-refresh'),
                    onPressed: busy ? null : () => _refresh(context, ref),
                    icon: gcal.syncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: Text(
                      gcal.syncing
                          ? Strings.googleCalendarRefreshing
                          : Strings.googleCalendarRefresh,
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('gcal-pick-calendars'),
                    onPressed: busy
                        ? null
                        : () => showGoogleCalendarPicker(context),
                    icon: const Icon(Icons.checklist_outlined),
                    label: const Text(Strings.googleCalendarPickCalendars),
                  ),
                  TextButton.icon(
                    key: const ValueKey('gcal-disconnect'),
                    onPressed: busy ? null : () => _disconnect(context, ref),
                    icon: const Icon(Icons.link_off),
                    label: const Text(Strings.googleCalendarDisconnect),
                  ),
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const ValueKey('gcal-connect'),
                  onPressed: busy ? null : () => _connect(context, ref),
                  icon: gcal.syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    gcal.syncing
                        ? Strings.googleCalendarRefreshing
                        : Strings.googleCalendarConnect,
                  ),
                ),
              ),
            ),
          const Divider(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              Strings.googleCalendarBadgeLabel,
              style: text.labelSmall?.copyWith(
                color: colors.mu,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          RadioGroup<bool>(
            groupValue: showBadge,
            onChanged: (value) {
              if (value != null) {
                ref.read(showGoogleBadgeProvider.notifier).set(value);
              }
            },
            child: const Column(
              children: [
                RadioListTile<bool>(
                  key: ValueKey('gcal-badge-show'),
                  value: true,
                  dense: true,
                  title: Text(Strings.googleCalendarShowBadge),
                ),
                RadioListTile<bool>(
                  key: ValueKey('gcal-badge-hide'),
                  value: false,
                  dense: true,
                  title: Text(Strings.googleCalendarHideBadge),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('gcal-manage-permissions'),
                onPressed: () => launchUrl(
                  _permissionsUri,
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text(Strings.googleCalendarManagePermissions),
              ),
            ),
          ),
        ],
        if (gcal.lastError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              gcal.lastError!,
              key: const ValueKey('gcal-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final ok = await ref
        .read(googleCalendarProvider.notifier)
        .connect(interactive: true);
    if (!context.mounted) return;
    if (ok) {
      showKadeNotice(
        context,
        Strings.googleCalendarConnected,
        kind: KadeNoticeKind.success,
      );
    }
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final ok = await ref
        .read(googleCalendarProvider.notifier)
        .refresh(interactive: true);
    if (!context.mounted) return;
    if (ok) {
      showKadeNotice(
        context,
        Strings.googleCalendarConnected,
        kind: KadeNoticeKind.success,
      );
    }
  }

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    await ref.read(googleCalendarProvider.notifier).disconnect();
    if (!context.mounted) return;
    showKadeNotice(
      context,
      Strings.googleCalendarDisconnected,
      kind: KadeNoticeKind.info,
    );
  }
}

/// Mục "Sao lưu": xuất / nhập file JSON dạng `SyncEnvelope` (D004, D027).
/// Không watch provider nào lúc build — chỉ đọc khi bấm nút.
class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          title: Text(Strings.backupSection),
          subtitle: Text(Strings.backupHint),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('backup-export'),
                onPressed: () => _export(context, ref),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  iconSize: 16,
                  textStyle: const TextStyle(
                    fontFamily: kadeBodyFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.upload_file_outlined),
                label: const Text(Strings.exportJson),
              ),
              OutlinedButton.icon(
                key: const ValueKey('backup-import'),
                onPressed: () => _import(context, ref),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  iconSize: 16,
                  textStyle: const TextStyle(
                    fontFamily: kadeBodyFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.file_open_outlined),
                label: const Text(Strings.importJson),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Xuất toàn bộ box (kể cả tombstone, D025) → file `kade_events_YYYY-MM-DD.json`.
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final envelope = SyncEnvelope(
      exportedAt: DateTime.now().toUtc(),
      deviceId: ref.read(deviceIdProvider),
      events: ref.read(userEventRepositoryProvider).all(),
    );
    final bool saved;
    try {
      saved = await ref
          .read(fileIoProvider)
          .saveJson(SyncEnvelope.fileName(DateTime.now()), envelope.encode());
    } catch (e) {
      if (context.mounted) {
        _notice(context, '${Strings.exportFailed} ($e)', KadeNoticeKind.error);
      }
      return;
    }
    if (!saved || !context.mounted) return;
    _notice(
      context,
      Strings.exported(envelope.activeCount),
      KadeNoticeKind.success,
    );
  }

  /// Chọn file → parse → dialog xác nhận → ghi đè theo id (D027).
  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final String? text;
    try {
      text = await ref.read(fileIoProvider).pickJson();
    } catch (e) {
      if (context.mounted) {
        _notice(context, '${Strings.importFailed} ($e)', KadeNoticeKind.error);
      }
      return;
    }
    if (text == null || !context.mounted) return;
    switch (SyncEnvelope.parse(text)) {
      case EnvelopeError(:final message):
        _notice(context, message, KadeNoticeKind.error);
      case EnvelopeOk(:final envelope):
        final n = envelope.activeCount;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(Strings.importConfirmTitle(n)),
            content: const Text(Strings.importConfirmBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(Strings.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(Strings.importButton),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
        await ref.read(userEventsProvider.notifier).importAll(envelope.events);
        if (!context.mounted) return;
        _notice(context, Strings.imported(n), KadeNoticeKind.success);
    }
  }

  void _notice(BuildContext context, String text, KadeNoticeKind kind) =>
      showKadeNotice(context, text, kind: kind);
}

class _YearTile extends StatelessWidget {
  const _YearTile({required this.year, required this.data});

  final int year;
  final YearOverride data;

  @override
  Widget build(BuildContext context) {
    String dates(Set<DateTime> s) =>
        (s.toList()..sort()).map(formatDate).join(', ');
    return ListTile(
      leading: const Icon(Icons.calendar_month_outlined),
      title: Text(Strings.yearTitle(year)),
      subtitle: Text(
        '${Strings.offDays}: ${data.off.isEmpty ? '—' : dates(data.off)}\n'
        '${Strings.workDays}: ${data.work.isEmpty ? '—' : dates(data.work)}',
      ),
      isThreeLine: true,
    );
  }
}

String _sourceText(ConfigSource s) => switch (s) {
  ConfigSource.none => Strings.sourceNone,
  ConfigSource.asset => Strings.sourceAsset,
  ConfigSource.cache => Strings.sourceCache,
  ConfigSource.remote => Strings.sourceRemote,
};

/// Câu báo cho user sau một lần kiểm tra cập nhật.
String fetchResultText(FetchResult r) => switch (r.outcome) {
  FetchOutcome.updated => Strings.fetchUpdated,
  FetchOutcome.upToDate => Strings.fetchUpToDate,
  FetchOutcome.skipped => Strings.fetchSkipped,
  FetchOutcome.noUrl => Strings.noConfigUrl,
  FetchOutcome.failed => '${Strings.fetchFailed} (${r.error})',
};
