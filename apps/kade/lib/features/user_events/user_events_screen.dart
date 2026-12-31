import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/android_interface.dart';
import '../../core/event_style.dart';
import '../../core/formats.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/google_calendar_provider.dart';
import '../../data/settings_provider.dart';
import '../../data/user_events_provider.dart';
import '../settings/reminder_settings.dart';

/// Danh sách sự kiện cá nhân (`/events`, mở từ Cài đặt → "Sự kiện của tôi").
class UserEventsScreen extends ConsumerWidget {
  const UserEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(activeUserEventsProvider);
    final gcalFeatureOn = ref.watch(enableGoogleCalendarProvider);
    final gcalState = ref.watch(googleCalendarProvider);
    final googleEvents = gcalFeatureOn && gcalState.enabled
        ? gcalState.visibleEvents
        : const [];
    final showGoogleBadge = ref.watch(showGoogleBadgeProvider);
    final colors = Theme.of(context).extension<KadeColors>()!;
    final showReminders = ref.watch(androidInterfaceProvider);
    final hasAny = events.isNotEmpty || googleEvents.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: Strings.back,
          icon: const BackButtonIcon(),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/settings'),
        ),
        title: const Text(Strings.myEvents),
      ),
      body: !hasAny && !showReminders
          ? const Center(child: Text(Strings.noUserEvents))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  children: [
                    if (showReminders) ...[
                      const Card(child: ReminderSettings()),
                      const SizedBox(height: 12),
                      if (!hasAny)
                        const Center(child: Text(Strings.noUserEvents)),
                    ],
                    for (final e in events)
                      Card(
                        color: colors.sf,
                        elevation: 1,
                        shadowColor: colors.sh,
                        margin: const EdgeInsets.only(bottom: 7),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: UserEventTag(event: e),
                          title: Text(e.title),
                          subtitle: Text(formatUserEventWhen(e)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/events/${e.id}'),
                        ),
                      ),
                    if (googleEvents.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                        child: Text(
                          Strings.googleCalendarSection,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.mu,
                              ),
                        ),
                      ),
                      for (final e in googleEvents)
                        Card(
                          color: colors.sf,
                          elevation: 1,
                          shadowColor: colors.sh,
                          margin: const EdgeInsets.only(bottom: 7),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: GoogleEventBadges(
                              color: googleEventColor(e),
                              showGgBadge: showGoogleBadge,
                              compactTile: false,
                            ),
                            title: Text(e.title),
                            subtitle: Text(
                              [
                                formatDate(e.startDateUtc),
                                if (e.timeRangeLabel != null) e.timeRangeLabel!,
                                if (e.calendarSummary != null &&
                                    e.calendarSummary!.isNotEmpty)
                                  e.calendarSummary!,
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openDay(context, e.startDateUtc),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: Strings.addEvent,
        onPressed: () => context.push('/events/new'),
        backgroundColor: colors.ac,
        foregroundColor: colors.on,
        elevation: 1,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text(Strings.addEvent),
      ),
    );
  }
}
