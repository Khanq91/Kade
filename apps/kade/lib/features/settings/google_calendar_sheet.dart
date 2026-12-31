// Calendar Picker (T5): BottomSheet trên mobile (< 600), Dialog trên desktop
// (≥ 600). Liệt kê các lịch Google kèm chấm màu gốc 100% và cảnh báo nhỏ cho
// lịch Ngày lễ Việt Nam (tránh trùng lễ Kade).
//
// Điểm móc 🔵 plan-public-release: bổ sung Consent Primer BottomSheet 3 gạch
// đầu dòng tại file này trước bước gọi OAuth Production.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/breakpoints.dart';
import '../../core/event_style.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/google_calendar_provider.dart';

/// Mở bộ chọn lịch Google Calendar (BottomSheet trên mobile, Dialog trên desktop).
Future<void> showGoogleCalendarPicker(BuildContext context) {
  final compact =
      layoutOf(MediaQuery.sizeOf(context).width) == AppLayout.compact;
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _GoogleCalendarPickerContent(isSheet: true),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: const _GoogleCalendarPickerContent(isSheet: false),
      ),
    ),
  );
}

class _GoogleCalendarPickerContent extends ConsumerWidget {
  const _GoogleCalendarPickerContent({required this.isSheet});

  final bool isSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gcal = ref.watch(googleCalendarProvider);
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    final list = gcal.calendars;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, isSheet ? 4 : 16, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    Strings.googleCalendarPickCalendars,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.tx,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: Strings.close,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    Strings.googleCalendarNoCalendars,
                    style: text.bodyMedium?.copyWith(color: colors.mu),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final cal = list[i];
                    final dotColor = googleHexColor(cal.backgroundColor);
                    return CheckboxListTile(
                      key: ValueKey('gcal-cal-${cal.id}'),
                      value: cal.selected,
                      controlAffinity: ListTileControlAffinity.trailing,
                      secondary: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      title: Text(
                        cal.summary,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.tx,
                        ),
                      ),
                      subtitle: cal.isHolidayCalendar
                          ? Text(
                              Strings.googleCalendarHolidayWarning,
                              style: text.bodySmall?.copyWith(
                                color: colors.offT,
                              ),
                            )
                          : null,
                      onChanged: (_) => ref
                          .read(googleCalendarProvider.notifier)
                          .toggleCalendar(cal.id),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
