import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/effects/kade_feedback.dart';
import '../../core/strings.dart';
import '../../data/reminder_scheduler.dart';
import '../../data/settings_provider.dart';

/// Mục "Nhắc nhở" (plan §5.1, bước 16): "Nhắc lễ trước N ngày" (0 = không).
/// Chọn > 0 → xin quyền thông báo ngay lúc đó (plan §5.4).
class ReminderSettings extends ConsumerWidget {
  const ReminderSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(holidayRemindDaysProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          title: Text(Strings.remindSection),
          subtitle: Text(Strings.remindHint),
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text(Strings.remindHolidayLabel),
          trailing: DropdownButton<int>(
            key: const ValueKey('remind-holiday'),
            value: days,
            items: [
              for (final o in HolidayRemindDaysNotifier.options)
                DropdownMenuItem(
                  value: o,
                  child: Text(
                    o == 0 ? Strings.remindNone : Strings.remindDaysBefore(o),
                  ),
                ),
            ],
            onChanged: (v) => v == null ? null : _set(context, ref, v),
          ),
        ),
      ],
    );
  }

  Future<void> _set(BuildContext context, WidgetRef ref, int days) async {
    await ref.read(holidayRemindDaysProvider.notifier).set(days);
    if (days == 0 || !context.mounted) return;
    final ok = await ref.read(reminderSchedulerProvider).requestPermission();
    if (ok || !context.mounted) return;
    showKadeNotice(
      context,
      Strings.notificationsDenied,
      kind: KadeNoticeKind.warning,
    );
  }
}
