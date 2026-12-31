import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/event_style.dart';
import 'package:kade/core/strings.dart';
import 'package:kade/core/theme/kade_theme_extension.dart';
import 'package:kade/data/local/user_event_repository.dart';
import 'package:kade/data/models/user_event.dart';
import 'package:kade/features/month_view/month_number_roll.dart';
import 'package:kade/features/month_view/month_view_screen.dart';

import 'test_app.dart';

void main() {
  Key key(int day) => ValueKey('day-2027-02-${day.toString().padLeft(2, '0')}');
  DayTile tile(WidgetTester t, int day) =>
      t.widget<DayTile>(find.byKey(key(day)));
  Finder inTile(int day, String text) =>
      find.descendant(of: find.byKey(key(day)), matching: find.text(text));

  testWidgets('2/2027: sự kiện, ngày nghỉ, nhãn ÂL/DL, mùng 1 "1/1"', (
    tester,
  ) async {
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
    expect(find.byType(DayTile), findsNWidgets(28));

    // 05/02 Giao thừa (âm) + nghỉ.
    expect(tile(tester, 5).cell.appEvents.map((e) => e.id), ['giao-thua']);
    expect(tile(tester, 5).cell.isOffDay, isTrue);
    expect(inTile(5, Strings.lunarTag), findsOneWidget);

    // 06–08/02 Tết + nghỉ; mùng 1 hiện "1/1".
    for (final d in [6, 7, 8]) {
      expect(tile(tester, d).cell.appEvents.map((e) => e.id), ['tet']);
      expect(tile(tester, d).cell.isOffDay, isTrue, reason: 'ngày $d');
      expect(inTile(d, Strings.lunarTag), findsOneWidget);
    }
    expect(inTile(6, '1/1'), findsOneWidget);
    expect(inTile(7, '2'), findsOneWidget);

    // 09/02 nghỉ bù từ overrides asset, không có sự kiện.
    expect(tile(tester, 9).cell.appEvents, isEmpty);
    expect(tile(tester, 9).cell.isOffDay, isTrue);

    // 14/02 Valentine (dương, quốc tế) không nghỉ.
    expect(tile(tester, 14).cell.appEvents.map((e) => e.id), ['valentine']);
    expect(tile(tester, 14).cell.isOffDay, isFalse);
    expect(inTile(14, Strings.solarTag), findsOneWidget);
    expect(inTile(14, Strings.lunarTag), findsNothing);

    // 20/02 Rằm tháng Giêng (âm, kỷ niệm).
    expect(tile(tester, 20).cell.appEvents.map((e) => e.id), [
      'ram-thang-gieng',
    ]);
    expect(tile(tester, 20).cell.isOffDay, isFalse);
    expect(inTile(20, Strings.lunarTag), findsOneWidget);

    // Mỗi ô là thẻ bo góc riêng nền `off`/`sf` tùy trạng thái (Phase 1,
    // REDESIGN_PLAN.md §3): ô nghỉ nền `off`, ô thường nền `sf`.
    Color? bg(int d) {
      final c = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(key(d)),
              matching: find.byType(Container),
            )
            .first,
      );
      return (c.decoration as BoxDecoration?)?.color;
    }

    final k = Theme.of(
      tester.element(find.byKey(key(6))),
    ).extension<KadeColors>()!;
    expect(bg(6), k.off);
    expect(bg(14), k.sf);

    // Chú giải (trong phần lịch — panel Sắp tới ở ≥ 600 nằm ngoài).
    Finder inCalendar(String text) => find.descendant(
      of: find.byType(MonthCalendar),
      matching: find.text(text),
    );
    expect(inCalendar(Strings.kindHoliday), findsOneWidget);
    expect(inCalendar(Strings.kindMemorial), findsOneWidget);
    expect(inCalendar(Strings.kindInternational), findsOneWidget);
    expect(inCalendar(Strings.tagLegend), findsOneWidget);
  });

  testWidgets('◀ ▶ và Hôm nay đổi tháng qua route', (tester) async {
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Strings.nextMonth));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(3, 2027)), findsOneWidget);

    await tester.tap(find.byTooltip(Strings.prevMonth));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.prevMonth));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(1, 2027)), findsOneWidget);

    await tester.tap(find.byTooltip(Strings.prevMonth));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(12, 2026)), findsOneWidget);

    await tester.tap(find.text(Strings.today));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    expect(find.text(Strings.monthTitle(now.month, now.year)), findsOneWidget);
  });

  testWidgets('vuốt trái → tháng sau', (tester) async {
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(DayTile).first, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(3, 2027)), findsOneWidget);
  });

  for (final web in [false, true]) {
    testWidgets('lưới bám theo trục vuốt trên ${web ? 'Web' : 'Android'}', (
      tester,
    ) async {
      setViewport(tester, const Size(390, 800));
      await tester.pumpWidget(
        await testApp('/2027/02?lunar=1', isWeb: web, androidInterface: !web),
      );
      await tester.pumpAndSettle();

      final current = find.byKey(key(10));
      final origin = tester.getCenter(current);
      final kind = web ? PointerDeviceKind.mouse : PointerDeviceKind.touch;
      final drag = await tester.startGesture(origin, kind: kind);
      await drag.moveBy(
        const Offset(-60, -20),
        timeStamp: const Duration(milliseconds: 180),
      );
      await tester.pump();
      final dragged = tester.getCenter(current) - origin;
      expect(dragged.dx, closeTo(-60, 1));
      expect(dragged.dy, closeTo(0, 1));
      expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
      await drag.moveBy(
        const Offset(-65, -10),
        timeStamp: const Duration(milliseconds: 400),
      );
      await drag.up(timeStamp: const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(3, 2027)), findsOneWidget);

      final next = find.byKey(const ValueKey('day-2027-03-10'));
      final nextOrigin = tester.getCenter(next);
      final reverse = await tester.startGesture(nextOrigin, kind: kind);
      await reverse.moveBy(
        const Offset(20, 60),
        timeStamp: const Duration(milliseconds: 180),
      );
      await tester.pump();
      final reverseDelta = tester.getCenter(next) - nextOrigin;
      expect(reverseDelta.dx, closeTo(0, 1));
      expect(reverseDelta.dy, closeTo(60, 1));
      await reverse.moveBy(
        const Offset(10, 65),
        timeStamp: const Duration(milliseconds: 400),
      );
      await reverse.up(timeStamp: const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
      expect(
        tester.widget<MonthViewScreen>(find.byType(MonthViewScreen)).lunar,
        isTrue,
      );

      await tester.fling(current, const Offset(0, -150), 900, deviceKind: kind);
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(3, 2027)), findsOneWidget);
      await tester.fling(next, const Offset(150, 0), 900, deviceKind: kind);
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
    });
  }

  testWidgets('thả khi vuốt ngắn và chậm → lưới trượt về', (tester) async {
    setViewport(tester, const Size(390, 800));
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();
    final day = find.byKey(key(10));
    final origin = tester.getCenter(day);
    final drag = await tester.startGesture(origin);
    await drag.moveBy(
      const Offset(0, -28),
      timeStamp: const Duration(milliseconds: 300),
    );
    await tester.pump();
    expect(tester.getCenter(day).dy, lessThan(origin.dy));
    await drag.moveBy(
      const Offset(0, -5),
      timeStamp: const Duration(milliseconds: 500),
    );
    await drag.up(timeStamp: const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    expect(tester.getCenter(day), origin);
    expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
    expect(find.byType(MonthNumberRoll), findsNothing);
  });

  testWidgets('nút ▶ cuộn thẳng số 12 đến 1 và giữ thao tác liên tiếp', (
    tester,
  ) async {
    setViewport(tester, const Size(390, 800));
    await tester.pumpWidget(await testApp('/2026/12'));
    await tester.pumpAndSettle();
    final day = find.byKey(const ValueKey('day-2026-12-10'));
    final origin = tester.getCenter(day);
    final next = find.byTooltip(Strings.nextMonth);
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final roll = tester.widget<MonthNumberRoll>(find.byType(MonthNumberRoll));
    expect(roll.from, (2026, 12));
    expect(roll.to, (2027, 1));
    expect(tester.getCenter(day).dx, lessThan(origin.dx));
    expect(tester.getCenter(day).dy, closeTo(origin.dy, 1));

    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
    expect(find.byType(MonthNumberRoll), findsNothing);
  });

  testWidgets('tap ô 6/2 → DayDetail Tết; Quay lại → giữ tháng', (
    tester,
  ) async {
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(key(6)));
    await tester.pumpAndSettle();
    expect(find.text('06/02/2027'), findsOneWidget);
    expect(find.text('Tết Nguyên đán'), findsOneWidget);

    await tester.tap(find.byTooltip(Strings.back));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
  });

  testWidgets('bottom nav: Đổi ngày, Cài đặt, về Lịch vẫn giữ 2/2027', (
    tester,
  ) async {
    await tester.pumpWidget(await testApp('/2027/02'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pumpAndSettle();
    expect(find.text(Strings.solarToLunarTitle), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text(Strings.myEvents), findsOneWidget); // đầu trang Cài đặt

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(Icons.calendar_month_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(2, 2027)), findsOneWidget);
  });

  testWidgets(
    'picker tháng dương → /2027/05; picker tháng âm → tháng chứa mùng 1',
    (tester) async {
      await tester.pumpWidget(await testApp('/2027/02'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(Strings.monthTitle(2, 2027)));
      await tester.pumpAndSettle();
      expect(find.text(Strings.pickMonth), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, '5'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(5, 2027)), findsOneWidget);

      // Tháng âm: chọn Chạp (12) năm 2026 → mùng 1 tháng Chạp Bính Ngọ = 08/01/2027.
      await tester.tap(find.text(Strings.lunarMonthButton));
      await tester.pumpAndSettle();
      expect(find.text(Strings.pickLunarMonth), findsOneWidget);
      await tester.tap(find.byTooltip(Strings.prevYear));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Chạp'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.monthTitle(1, 2027)), findsOneWidget);
    },
  );

  testWidgets('/ → tháng hiện tại; /2027/13 → tháng hiện tại', (tester) async {
    final now = DateTime.now();
    await tester.pumpWidget(await testApp('/'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(now.month, now.year)), findsOneWidget);

    await tester.pumpWidget(await testApp('/2027/13'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.monthTitle(now.month, now.year)), findsOneWidget);
  });

  testWidgets('ô lịch giới hạn nhãn và hiện +N theo số hàng 4/5/6 của tháng', (
    tester,
  ) async {
    expect(maxEventTagsForRows(4), 3);
    expect(maxEventTagsForRows(5), 2);
    expect(maxEventTagsForRows(6), 1);

    final box = await memoryUserEventsBox();
    final repo = UserEventRepository(box);
    Future<void> addEvents(int year, int month, int day, int count) async {
      final at = DateTime.utc(year, month, day);
      for (var i = 0; i < count; i++) {
        await repo.put(
          UserEvent(
            id: '$year-$month-$day-$i',
            title: 'Lịch $i',
            type: CalendarType.solar,
            day: day,
            month: month,
            year: year,
            colorIndex: i,
            createdAt: at,
            updatedAt: at,
          ),
        );
      }
    }

    // 2/2027 (4 hàng): 5 lịch → 3 nhãn + "+2"; 3 lịch → 3 nhãn, không có +N.
    await addEvents(2027, 2, 10, 5);
    await addEvents(2027, 2, 11, 3);
    // 12/2026 (5 hàng): 5 lịch → 2 nhãn + "+3"; 2 lịch → 2 nhãn, không có +N.
    await addEvents(2026, 12, 10, 5);
    await addEvents(2026, 12, 11, 2);
    // 11/2026 (6 hàng): 4 lịch → 1 nhãn + "+3"; 1 lịch → 1 nhãn, không có +N.
    await addEvents(2026, 11, 10, 4);
    await addEvents(2026, 11, 11, 1);

    void checkTile(String iso, int expectedTags, String? expectedMore) {
      final dayFinder = find.byKey(ValueKey('day-$iso'));
      expect(
        find.descendant(of: dayFinder, matching: find.byType(TypeTag)),
        findsNWidgets(expectedTags),
      );
      final moreFinder = find.descendant(
        of: dayFinder,
        matching: find.byType(MoreEventsTag),
      );
      if (expectedMore == null) {
        expect(moreFinder, findsNothing);
      } else {
        expect(moreFinder, findsOneWidget);
        expect(
          find.descendant(of: moreFinder, matching: find.text(expectedMore)),
          findsOneWidget,
        );
      }
    }

    setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(await testApp('/2027/02', userEventsBox: box));
    await tester.pumpAndSettle();
    checkTile('2027-02-10', 3, '+2');
    checkTile('2027-02-11', 3, null);

    await tester.pumpWidget(await testApp('/2026/12', userEventsBox: box));
    await tester.pumpAndSettle();
    checkTile('2026-12-10', 2, '+3');
    checkTile('2026-12-11', 2, null);

    await tester.pumpWidget(await testApp('/2026/11', userEventsBox: box));
    await tester.pumpAndSettle();
    checkTile('2026-11-10', 1, '+3');
    checkTile('2026-11-11', 1, null);
  });
}
