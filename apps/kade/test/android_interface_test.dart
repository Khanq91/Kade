import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/effects/depth_page_transition.dart';
import 'package:kade/core/event_style.dart';
import 'package:kade/core/strings.dart';
import 'package:kade/data/local/user_event_repository.dart';
import 'package:kade/data/models/user_event.dart';
import 'package:kade/features/day_detail/day_detail_screen.dart';
import 'package:kade/features/settings/theme_screen.dart';
import 'package:kade/features/shell/muzicz_dock.dart';
import 'package:kade/features/shell/snap_rail_navigation_bar.dart';
import 'package:kade/features/upcoming/upcoming_screen.dart';

import 'test_app.dart';

void main() {
  testWidgets(
    'Android mở các nhóm Cài đặt bằng Depth và giữ Nhắc nhở khi danh sách trống',
    (tester) async {
      setViewport(tester, const Size(360, 720));
      await tester.pumpWidget(
        await testApp(
          '/settings',
          androidInterface: true,
          today: DateTime.utc(2027, 2, 6),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(Strings.syncSection), findsNothing);
      expect(find.text(Strings.remindSection), findsNothing);
      await tester.tap(find.text(Strings.dataSyncTitle));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final depth = tester.widgetList<DepthPageTransition>(
        find.byType(DepthPageTransition),
      );
      expect(depth.any((view) => view.animation.isAnimating), isTrue);
      expect(depth.any((view) => view.secondaryAnimation.isAnimating), isTrue);
      await tester.pumpAndSettle();
      expect(find.text(Strings.syncSection), findsOneWidget);
      expect(find.text(Strings.backupSection), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text(Strings.myEvents));
      await tester.pumpAndSettle();
      expect(find.text(Strings.remindSection), findsOneWidget);
      expect(find.text(Strings.noUserEvents), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(Strings.remindSection)).dy,
        lessThan(tester.getTopLeft(find.text(Strings.noUserEvents)).dy),
      );
    },
  );

  testWidgets('Android ghép xem trước, lan màu từ nút Tối và lưu kiểu dock', (
    tester,
  ) async {
    setViewport(tester, const Size(360, 740));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final settings = await memorySettingsBox();
    await tester.pumpWidget(
      await testApp(
        '/settings',
        androidInterface: true,
        settingsBox: settings,
        today: DateTime.utc(2027, 2, 6),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.themeTitle));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('palette-preview-card'));
    expect(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('theme-mint')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text(Strings.themePreview.toUpperCase()),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text(Strings.themeDark));
    await tester.tap(find.text(Strings.themeDark));
    await tester.pump();
    expect(find.byType(RawImage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect(settings.get('darkMode'), true);
    expect(
      Theme.of(tester.element(find.byType(ThemeScreen))).brightness,
      Brightness.dark,
    );

    final compact = find.text(Strings.navigationCompact);
    await tester.ensureVisible(compact);
    await tester.tap(compact);
    await tester.pumpAndSettle();
    expect(settings.get('dockStyle'), 'compact');

    final widgetCount = find.byKey(
      const ValueKey('widget-upcoming-count-control'),
    );
    await tester.ensureVisible(widgetCount);
    expect(settings.containsKey('widgetUpcomingCount'), isFalse);
    await tester.tap(find.text(Strings.widgetUpcomingOption(5)));
    await tester.pumpAndSettle();
    expect(settings.get('widgetUpcomingCount'), 5);
    await tester.tap(find.text(Strings.widgetUpcomingOption(3)));
    await tester.pumpAndSettle();
    expect(settings.get('widgetUpcomingCount'), 3);

    final fancy = find.text(Strings.graphicsFancy);
    await tester.ensureVisible(fancy);
    await tester.tap(fancy);
    await tester.pump();
    expect(settings.get('graphicsMode'), 'fancy');
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(MuziczCompactBar), findsOneWidget);
    expect(find.byType(TodayDockCard), findsOneWidget);
    expect(
      tester.widget<TodayDockCard>(find.byType(TodayDockCard)).glass,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android mở thẻ ở dock Đầy đủ, vuốt qua mục cá nhân và mở đúng tab/trang',
    (tester) async {
      setViewport(tester, const Size(360, 640));
      final date = DateTime.utc(2027, 2, 6);
      final events = await memoryUserEventsBox();
      await UserEventRepository(events).put(
        UserEvent(
          id: 'today-personal',
          title: 'Hẹn cá nhân',
          type: CalendarType.solar,
          day: date.day,
          month: date.month,
          year: date.year,
          createdAt: date,
          updatedAt: date,
        ),
      );
      await tester.pumpWidget(
        await testApp(
          '/2027/02',
          androidInterface: true,
          today: date,
          userEventsBox: events,
        ),
      );
      expect(find.byType(TodayDockCard), findsNothing);
      await tester.pumpAndSettle();
      final dock = find.byType(TodayDockCard);
      final card = tester.widget<TodayDockCard>(dock);
      expect(find.byType(SnapRailNavigationBar), findsOneWidget);
      expect(card.items.first.type, CalendarType.lunar);
      expect(card.items.last.title, 'Hẹn cá nhân');
      final firstEvent = card.items.first.appEvent!;
      expect(_avatarColors(tester, dock), contains(kindColor(firstEvent.kind)));
      expect(
        find.descendant(of: dock, matching: find.text('${card.items.length}')),
        findsOneWidget,
      );
      final swipe = find.descendant(of: dock, matching: find.byType(PageView));
      for (var i = 1; i < card.items.length; i++) {
        await tester.fling(swipe, const Offset(-180, 0), 600);
        await tester.pumpAndSettle();
      }
      final personal = find.descendant(
        of: dock,
        matching: find.text('Hẹn cá nhân'),
      );
      expect(personal.hitTestable(), findsOneWidget);
      expect(_avatarColors(tester, dock), contains(userEventColors.first));
      await tester.tap(personal);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DayDetailScreen>(find.byType(DayDetailScreen)).date,
        date,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(Strings.openUpcoming));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(find.byType(UpcomingScreen)).dx, greaterThan(0));
      await tester.pumpAndSettle();
      expect(find.byType(UpcomingScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final compact in [false, true]) {
    testWidgets('Ẩn và mở thẻ Hôm nay trong phiên (compact: $compact)', (
      tester,
    ) async {
      setViewport(tester, const Size(390, 780));
      final date = DateTime.utc(2027, 2, 6);
      final settings = await memorySettingsBox();
      if (compact) await settings.put('dockStyle', 'compact');
      Future<Widget> app() => testApp(
        '/2027/02',
        androidInterface: true,
        today: date,
        settingsBox: settings,
      );
      await tester.pumpWidget(await app());
      await tester.pumpAndSettle();

      final card = find.byType(TodayDockCard);
      final openToggle = find.byTooltip(Strings.todayDockShow);
      final hideToggle = find.byTooltip(Strings.todayDockHide);
      final originalY = tester.getTopLeft(card).dy;
      await tester.tap(hideToggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.getTopLeft(card).dy, greaterThan(originalY));
      expect(card.hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(openToggle.hitTestable(), findsOneWidget);

      final tab = compact
          ? find.byTooltip(Strings.navUpcoming)
          : find.text(Strings.navUpcoming);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await tester.tap(openToggle);
      await tester.pumpAndSettle();
      expect(card.hitTestable(), findsOneWidget);
      await tester.tap(hideToggle);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await app());
      await tester.pumpAndSettle();
      expect(card.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tinh gọn vuốt từ số đếm, lặp mục và chuyển tab có hướng', (
    tester,
  ) async {
    setViewport(tester, const Size(390, 780));
    final date = DateTime.utc(2026, 12, 10);
    final events = await memoryUserEventsBox();
    final repo = UserEventRepository(events);
    for (final (i, title) in ['Hẹn một', 'Hẹn hai'].indexed) {
      await repo.put(
        UserEvent(
          id: '$i',
          title: title,
          type: CalendarType.solar,
          day: date.day,
          month: date.month,
          year: date.year,
          colorIndex: i + 5,
          createdAt: date,
          updatedAt: date,
        ),
      );
    }
    final settings = await memorySettingsBox();
    await settings.put('dockStyle', 'compact');
    await tester.pumpWidget(
      await testApp(
        '/2026/12',
        androidInterface: true,
        today: date,
        userEventsBox: events,
        settingsBox: settings,
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byType(TodayDockCard);
    Finder inside(String text) =>
        find.descendant(of: card, matching: find.text(text));
    final initial = tester
        .widget<Text>(
          find.descendant(of: card, matching: find.textContaining('Hẹn')),
        )
        .data!;
    final next = initial == 'Hẹn một' ? 'Hẹn hai' : 'Hẹn một';
    final x = tester.getTopLeft(inside(initial)).dx;
    final gesture = await tester.startGesture(tester.getCenter(inside('2')));
    await gesture.moveBy(const Offset(-42, 0));
    await tester.pump(const Duration(milliseconds: 90));
    expect(tester.getTopLeft(inside(initial)).dx, lessThan(x));
    await gesture.moveBy(const Offset(-120, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(inside(next).hitTestable(), findsOneWidget);
    expect(
      _avatarColors(tester, card),
      contains(userEventColors[next == 'Hẹn hai' ? 6 : 5]),
    );
    await tester.fling(inside('2'), const Offset(-150, 0), 700);
    await tester.pumpAndSettle();
    expect(inside(initial).hitTestable(), findsOneWidget);

    final ink = tester.widget<InkWell>(
      find.ancestor(of: inside(initial), matching: find.byType(InkWell)),
    );
    expect(ink.splashFactory, NoSplash.splashFactory);
    expect(
      ink.overlayColor!.resolve({WidgetState.pressed}),
      Colors.transparent,
    );

    await tester.tap(find.byTooltip(Strings.navUpcoming));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(tester.getTopLeft(find.byType(UpcomingScreen)).dx, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(UpcomingScreen)).dx, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kéo mở và đóng Chi tiết từ dock, hủy kéo ngắn', (tester) async {
    setViewport(tester, const Size(390, 780));
    final date = DateTime.utc(2027, 2, 6);
    final settings = await memorySettingsBox();
    await settings.put('dockStyle', 'compact');
    await tester.pumpWidget(
      await testApp(
        '/2027/02',
        androidInterface: true,
        today: date,
        settingsBox: settings,
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byType(TodayDockCard);
    final detail = find.byType(DayDetailScreen);
    final start = tester.getCenter(card) - const Offset(56, 0);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(0, -60));
    await tester.pump();
    expect(detail, findsOneWidget);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(detail, findsNothing);

    await tester.flingFrom(start, const Offset(0, -230), 750);
    await tester.pumpAndSettle();
    expect(tester.widget<DayDetailScreen>(detail).date, date);
    final list = find.descendant(of: detail, matching: find.byType(ListView));
    await tester.dragFrom(
      tester.getTopLeft(list) + const Offset(170, 55),
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget);
    await tester.dragFrom(
      tester.getTopLeft(list) + const Offset(170, 55),
      const Offset(0, 165),
    );
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget);
    await tester.dragFrom(
      tester.getTopLeft(list) + const Offset(170, 55),
      const Offset(0, 230),
    );
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(card.hitTestable(), findsOneWidget);

    // Cùng ngày mở theo đường Lịch vẫn là trang Chi tiết thông thường.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      await testApp('/d/2027-02-06', androidInterface: true, today: date),
    );
    await tester.pumpAndSettle();
    await tester.flingFrom(
      tester.getTopLeft(list) + const Offset(170, 55),
      const Offset(0, 230),
      750,
    );
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Iterable<Color?> _avatarColors(WidgetTester tester, Finder card) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.child is SizedBox &&
              (widget.child as SizedBox).width == 35,
        ),
      ),
    )
    .map((widget) => (widget.decoration as BoxDecoration).color);
