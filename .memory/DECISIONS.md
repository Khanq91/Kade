# DECISIONS — Kade

Append-only. Đọc hết trước khi hỏi user bất cứ câu "nên chọn A hay B" nào.
Format và quy tắc ghi: xem `AGENTS.md` §4.

## 2026-09-09 — D001 — Tên app: Kade
- Bởi: user
- Quyết định: app tên "Kade". Package Flutter `apps/kade`, Android applicationId do user chốt khi tạo project (xem PROGRESS "Cần user làm").
- Lý do: convention đặt tên của user.
- Hệ quả: không.

## 2026-09-09 — D002 — Target MVP: web + Android, iOS lùi phase sau
- Bởi: user
- Quyết định: MVP build web (PWA) và Android. iOS (app + WidgetKit) là Phase 5.
- Lý do: ưu tiên nhanh; iOS widget tốn công hơn.
- Hệ quả: `platform/` vẫn tách interface để sau thêm iOS không phải sửa UI. Không viết code iOS ở MVP.

## 2026-09-09 — D003 — Stack
- Bởi: user (theo đề xuất)
- Quyết định: Riverpod (không codegen), go_router, Hive CE, freezed + json_serializable, home_widget, flutter_local_notifications + timezone, google_sign_in + googleapis.
- Lý do: chạy được cả web lẫn Android không cần native setup thêm; Hive CE có IndexedDB.
- Hệ quả: không dùng Isar/Drift/sqflite.

## 2026-09-09 — D004 — Export/Import JSON trong MVP
- Bởi: user
- Quyết định: có Export/Import file JSON, format = `SyncEnvelope` (plan §2.5), dùng chung với file sync trên Drive.
- Lý do: user web không đăng nhập Google vẫn có cách giữ dữ liệu.
- Hệ quả: 1 serializer cho cả 2 tính năng.

## 2026-09-09 — D005 — Quy tắc tháng nhuận mặc định: firstMonth
- Bởi: user
- Quyết định: sự kiện âm lịch lặp hàng năm rơi vào năm có tháng nhuận trùng tháng → mặc định lấy tháng chính (tháng đầu). User đổi được từng sự kiện (`LeapMonthRule`: firstMonth | secondMonth | both).
- Lý do: tục lệ phổ biến.
- Hệ quả: không.

## 2026-09-09 — D006 — Ngày lễ quốc tế: ~10 ngày
- Bởi: user
- Quyết định: danh sách ở plan §2.2. Ngày của Mẹ/Cha (rule "CN thứ N của tháng") CHƯA chốt — agent hỏi user khi làm Phase 1 bước 4, hoặc bỏ nếu user không trả lời.
- Lý do: tránh nhồi.
- Hệ quả: `Event` có thể cần field `nthWeekday` nếu giữ 2 ngày này.

## 2026-09-09 — D007 — Sync qua Google Drive appDataFolder, trong MVP
- Bởi: user (hỏi Google Sheets trước, chọn appDataFolder theo đề xuất)
- Quyết định: sync sự kiện cá nhân = 1 file `kade_events.json` trong appDataFolder của user, scope `drive.appdata`. Không dùng Sheets, không backend riêng. Merge theo `updatedAt`, last-write-wins, tombstone `deletedAt`.
- Lý do: scope non-sensitive không cần verify; blob JSON = format Export/Import; không dính rate limit Sheets.
- Hệ quả: `UserEvent` có `deletedAt`; xóa = soft delete; purge tombstone > 90 ngày sau khi đã sync.

## 2026-09-09 — D008 — Nghỉ bù theo năm: remote config từ Google Sheet qua Apps Script
- Bởi: user
- Quyết định: user sở hữu 1 Sheet tab `overrides`; Apps Script `doGet` trả JSON; app fetch ≤ 1 lần/24h, cache Hive, fallback `assets/overrides.json`. Setup: `docs/setup-google.md`.
- Lý do: sửa nghỉ bù không cần release.
- Hệ quả: nếu CORS từ Flutter web lỗi (verify Phase 1 bước 5) → đổi nguồn sang GitHub raw JSON, Sheet chỉ là nơi soạn. Ghi DECISIONS mới khi đó.

## 2026-09-09 — D009 — Engine: port `docs/reference/amlich-aa98.js` (Hồ Ngọc Đức), múi giờ cố định +7
- Bởi: user (theo đề xuất)
- Quyết định: `lunar_core` port 1:1 từ reference, giữ tên hàm để dễ đối chiếu. Fixture `tet_1900_2100.json` sinh từ chính reference → test port khớp reference 100%.
- Lý do: thuật toán chuẩn de facto của lịch VN.
- Hệ quả: **License reference là "personal, non-commercial use"** (xem header file). Nếu Kade sẽ thu tiền / có quảng cáo → cần user quyết định: (a) xin phép tác giả, (b) viết lại từ Meeus độc lập, (c) giữ non-commercial. → MỞ, hỏi user trước Phase 3 release. Fixture là output của thuật toán, không phải nguồn độc lập; sanity check ngoài: `docs/reference/README.md`.

## 2026-09-09 — D010 — Memory cho agent: `.memory/` 3 file
- Bởi: user
- Quyết định: mọi agent đọc `.memory/PROGRESS.md`, `DECISIONS.md`, `ERRORS.md` đầu session và ghi theo quy tắc `AGENTS.md` §4.
- Lý do: nhiều agent (Claude Code, Codex) thay phiên làm cùng repo.
- Hệ quả: `CLAUDE.md` chỉ import `AGENTS.md`.

## 2026-09-10 — D011 — Root pubspec = workspace root; scaffold `flutter create` ở root giữ nguyên chờ user
- Bởi: agent
- Quyết định: `pubspec.yaml` root đổi từ app Flutter scaffold (commit "PROJECT UPLOAD") thành workspace root: `workspace: [packages/*]`; `apps/*` để comment, bật khi có `apps/kade`. Các file scaffold còn lại ở root (`lib/main.dart`, `test/widget_test.dart`, `android/`, `web/`, `.metadata`, `README.md`, `analysis_options.yaml`) KHÔNG xóa, KHÔNG move.
- Lý do: plan §1 đặt app ở `apps/kade`; user dặn bước 1 chưa tạo `apps/kade`; xóa hay move scaffold (kèm `android/` applicationId `com.kade.kade`) là việc user quyết.
- Hệ quả: `dart analyze` / `dart test` chạy ở root sẽ lỗi vì `lib/main.dart` import flutter mà root không có dep → chỉ chạy trong từng package (`cd packages/lunar_core`). Việc chờ user ghi ở PROGRESS "Cần user làm".

## 2026-09-10 — D012 — API `lunar_core` bước 1
- Bởi: agent
- Quyết định: `lib/src/amlich.dart` giữ nguyên tên hàm JS kể cả viết hoa (`NewMoon`, `SunLongitude`, `INT`) với `ignore_for_file: non_constant_identifier_names`; mảng JS → record cùng thứ tự. API public (`lib/lunar_core.dart`): `LunarDate{day, month, year, isLeapMonth}`; `solarToLunar(DateTime, {double timeZone = 7})` chỉ dùng y/m/d của input; `lunarToSolar(LunarDate, {timeZone = 7})` trả `DateTime.utc` 0h, hoặc `null` nếu ngày âm không tồn tại (kiểm bằng round-trip `solarToLunar(kết quả) == input`, thay cho `[0,0,0]` của JS).
- Lý do: tên 1:1 để đối chiếu từng hàm; `DateTime.utc` tránh lệch DST/local; `null` để UI converter (Phase 1) dùng thẳng, không cần check `[0,0,0]`.
- Hệ quả: app khi so ngày phải so theo y/m/d hoặc dùng `DateTime.utc`, không so trực tiếp với `DateTime.now()` local. `timeZone` kiểu `double` (theo reference), app luôn dùng mặc định 7.

## 2026-09-10 — D013 — (MỞ) Bug "ngày 0" trong reference: giữ 1:1 hay sửa
- Bởi: agent (chờ user chốt)
- Quyết định: TẠM giữ port 1:1 theo D009 → port tái hiện đúng quirk của reference. Test `reference_quirks_test.dart` ghim 2 ngày này và sẽ đỏ khi sửa. Đề xuất SỬA: thêm 1 dòng sau fallback hiện có trong `convertSolar2Lunar` — `if (monthStart > dayNumber) monthStart = getNewMoonDay(k - 1, timeZone);` — ở CẢ `docs/reference/amlich-aa98.js` và port, rồi `node tools/gen_fixture.js` sinh lại fixture, sửa README + xóa quirk test. Cần chốt trước Phase 0 bước 3 (bảng const sẽ đóng băng kết quả).
- Lý do: reference trả `0/4/2054` cho 2054-05-07 và `0/3/2062` cho 2062-04-09 (JS gốc chạy node cho cùng kết quả — chi tiết ERRORS E005). Theo chính sóc mà thuật toán tính ra, đúng phải là 30/3/2054 và 30/2/2062. Sửa = lệch D009 và đổi reference (README nói "không nên") → không tự quyết.
- Hệ quả: nếu giữ, app hiện "ngày 0" ở 2 ngày trên. Nếu sửa: fixture 2054 (tháng 3: 29→30 ngày, tháng 4 start 05-07→05-08, 30→29) và 2062 (tháng 2: 29→30, tháng 3 start 04-09→04-10, 30→29) đổi.

## 2026-09-10 — D014 — Chốt D013: SỬA bug "ngày 0" trong reference + port, sinh lại fixture
- Bởi: user ("ok theo đề xuất")
- Quyết định: thêm 1 lần lùi sóc trong `convertSolar2Lunar` (`if (monthStart > dayNumber) monthStart = getNewMoonDay(k-1, timeZone)`) ở cả `docs/reference/amlich-aa98.js` (đánh dấu `Kade patch`) và `packages/lunar_core/lib/src/amlich.dart`. Fixture `tet_1900_2100.json` sinh lại bằng `node tools/gen_fixture.js` từ JS đã patch. README reference ghi mục "Patch". Xóa `reference_quirks_test.dart`, thay bằng `reference_patch_test.dart` (2054-05-07 = 30/3/2054, 2062-04-09 = 30/2/2062, mọi ngày day ∈ 1..30).
- Lý do: ngày âm 0 là sai hiển nhiên; patch chỉ mở rộng fallback sẵn có, không đổi công thức thiên văn.
- Hệ quả: D009 "port 1:1" nay hiểu là 1:1 với reference ĐÃ PATCH (1 chỗ, có đánh dấu). Fixture 2054 (tháng 3: 30 ngày, tháng 4 start 05-08) và 2062 (tháng 2: 30 ngày, tháng 3 start 04-10) đổi; các năm khác giữ nguyên.

## 2026-09-10 — D015 — Scaffold Flutter ở root là project của user → chuyển vào `apps/kade`
- Bởi: user (xác nhận "project t tự tạo trong Android Studio"), agent thực hiện
- Quyết định: `git mv` toàn bộ scaffold (`lib/`, `test/`, `android/`, `web/`, `.metadata`, `README.md`) vào `apps/kade/`; khôi phục `apps/kade/pubspec.yaml` từ commit `5f8f34a` + thêm `resolution: workspace`; copy `analysis_options.yaml`; root `pubspec.yaml` bật `apps/*`. Không đổi applicationId (`com.kade.kade`) lúc này — user đã chốt `vn.kade.kade`, làm ở Phase 2 bước 10 như PROGRESS ghi.
- Lý do: plan §1 đặt app ở `apps/kade`; root không thể vừa là workspace root vừa là app Flutter; giữ `android/`, `web/` do user tạo thay vì `flutter create` lại.
- Hệ quả: Sửa D011 (scaffold không còn ở root). Lệnh `dart pub get` ở root vẫn chạy được với app Flutter trong workspace (Dart của Flutter SDK), `flutter pub get` cũng được. Verify: `flutter analyze` + `flutter test` trong `apps/kade` pass.

## 2026-09-10 — D016 — Quy ước bước 2: can chi, tiết khí, hoàng đạo, DayInfo (chờ user đối chiếu)
- Bởi: agent (giá trị cụ thể chờ user xác nhận bằng lịch vạn niên)
- Quyết định: (1) Can chi theo công thức Hồ Ngọc Đức bản web: năm `(y+6)%10, (y+8)%12`; tháng `(y*12+m+3)%10, (m+1)%12`, tháng nhuận cùng can chi tháng chính (không gắn "(nhuận)" vào chuỗi, UI tự thêm); ngày `(jd+9)%10, (jd+1)%12`; giờ `((jd-1)*2 + chiGiờ)%10`. (2) Tiết khí: 24 mốc 15°, tính `SunLongitude` tại 0h địa phương (+7); `tietKhiOf(d)` trả tên tiết khí mới nếu chỉ số ở 0h ngày d+1 khác 0h ngày d (Mặt Trời vượt mốc trong ngày d → ngày d là ngày đầu tiết). Danh sách tên bắt đầu Xuân phân. (3) Giờ hoàng đạo: bảng 12 dòng theo chi ngày (GIO_HD của HND), định dạng "Tý (23-1)". (4) Ngày hoàng đạo: bảng 12×12 chi tháng × chi ngày, sinh từ vòng 12 thần với Thanh Long khởi Tý ở tháng Dần, +2 chi mỗi tháng; 6 thần hoàng đạo: Thanh Long, Minh Đường, Kim Quỹ, Kim Đường, Ngọc Đường, Tư Mệnh. Có `thanOfDay()` trả tên thần. (5) `DayInfo` immutable, `solar` chuẩn hóa về `DateTime.utc` y/m/d.
- Lý do: các công thức là chuẩn phổ biến của lịch VN; bảng ngày hoàng đạo viết tường minh để user dò từng dòng, có test kiểm bảng == vòng 12 thần.
- Hệ quả: test hiện tại chỉ kiểm cấu trúc (chu kỳ 60, 24 tiết khí/năm, 6 giờ HĐ/ngày...). Sau khi user xác nhận output `example/day_info_example.dart` → thêm test giá trị cố định, commit "phase0-step2: ...". Nếu user báo lệch → sửa bảng/công thức, ghi DECISIONS mới.

## 2026-09-10 — D017 — User xác nhận output bước 2 → test giá trị cố định
- Bởi: user ("ổn thì tiếp tục" sau khi tự chạy `example/day_info_example.dart` và xem 10 ngày + 24 tiết khí 2025)
- Quyết định: chốt công thức/bảng của D016. Toàn bộ output (10 ngày: âm lịch, can chi năm/tháng/ngày/giờ Tý, tiết khí, 6 giờ hoàng đạo, ngày hoàng đạo + thần; 24 ngày tiết khí 2025) thành test cố định `test/day_info_fixed_test.dart`.
- Lý do: theo prompt bước 2, chỉ chốt fixture sau khi user đối chiếu lịch vạn niên.
- Hệ quả: đổi bất kỳ công thức/bảng nào ở can_chi / tiet_khi / hoang_dao → test này đỏ → cần DECISIONS mới + user xác nhận lại.

## 2026-09-10 — D018 — Runtime tra bảng const 1900–2100 khi múi giờ 7, ngoài đó tính trực tiếp
- Bởi: agent (theo đề xuất trong prompt bước 3)
- Quyết định: `tools/gen_lunar_table.dart` (chạy ở root: `dart run tools/gen_lunar_table.dart && dart format packages/lunar_core`) sinh `packages/lunar_core/lib/src/table_1900_2100.dart`: 201 entry `(JD mùng 1 Tết, tháng nhuận | 0, bitmask 13 bit tháng 30 ngày)`. `solarToLunar`/`lunarToSolar` public: nếu `timeZone == 7` và ngày/năm nằm trong bảng → tra bảng (`lib/src/lunar_table.dart`), ngược lại → `solarToLunarComputed`/`lunarToSolarComputed` (thuật toán, vẫn export). Root `pubspec.yaml` thêm `dev_dependencies: lunar_core: any` để script trong `tools/` import được và analyze sạch.
- Lý do: (1) kết quả cố định, không phụ thuộc `sin()` của VM / dart2js / wasm ở biên nửa đêm; (2) nhanh hơn nhiều cho MonthView/Upcoming quét nhiều ngày; (3) vẫn chạy được ngoài 1900–2100 và múi giờ khác nhờ fallback.
- Hệ quả: đổi thuật toán (amlich.dart) → phải chạy lại generator; `test/lunar_table_test.dart` so bảng == runtime cho mọi ngày 1900–2100 và mọi tổ hợp (năm, tháng, nhuận, ngày 1–30) nên quên sinh lại sẽ đỏ. Fixture test (`fixture_test.dart`) giờ đi qua đường bảng; đường tính trực tiếp được phủ bởi test bảng == runtime.

## 2026-09-10 — D019 — Chốt D006 + nội dung 3 danh sách sự kiện app (`calendar_data`)
- Bởi: user (D006: "giữ ngày mẹ/cha"); agent đề xuất danh sách
- Quyết định: (1) `Event` thêm `NthWeekday? nthWeekday` (thứ X lần thứ N trong tháng, chỉ lịch dương); Ngày của Mẹ = CN thứ 2 tháng 5, Ngày của Cha = CN thứ 3 tháng 6. (2) `vnHolidays` = ngày nghỉ cố định theo Bộ luật Lao động 2019 Điều 112: Tết Dương lịch 1/1, Tết Nguyên đán mùng 1–3 (durationDays 3 theo plan §2.2), Giỗ Tổ 10/3 âm, 30/4, 1/5, 2/9. Ngày nghỉ thêm theo năm (30 Tết, mùng 4–5, ngày thứ 2 Quốc khánh, nghỉ bù) đi qua YearOverride, không hardcode. (3) `international` đúng plan §2.2 trừ "Năm mới 1/1" gộp vào "Tết Dương lịch" (vnHoliday) để không hiện 2 dòng cùng ngày → 9 mục. (4) `vnMemorials` (22 mục, KHÔNG ảnh hưởng ngày nghỉ) là ĐỀ XUẤT, chờ user duyệt: dương 3/2, 27/2, 8/3, 26/3, 7/5, 19/5, 21/6, 28/6, 27/7, 19/8, 10/10, 13/10, 20/10, 20/11, 22/12; âm 15/1, 3/3, 15/4, 5/5, 15/7, 15/8, 23/12.
- Lý do: plan chỉ liệt kê danh sách quốc tế và vài ví dụ (30/4, 2/9, Tết, Giỗ Tổ, Trung Thu, 20/10); danh sách nghỉ là luật, danh sách kỷ niệm là lựa chọn biên tập → user quyết.
- Hệ quả: user thêm/bớt mục trong `packages/calendar_data/lib/src/events.dart` chỉ là sửa dữ liệu; test `events_test.dart` kiểm cấu trúc, `resolve_month_test.dart` dùng vài id cụ thể (thanh-lap-dang, thay-thuoc, ram-thang-gieng, doan-ngo) → đổi id thì sửa test.

## 2026-09-10 — D020 — API `calendar_data`: resolveMonth chỉ gộp sự kiện app; sự kiện âm chỉ tháng chính
- Bởi: agent
- Quyết định: `resolveMonth(year, month, {overrides, events})` → `Map<DateTime(utc 0h), DayEvents{date, appEvents, isOffDay}>`; `eventsOn(date)`; `isOffDay` đúng công thức plan §3.2 (`work` thắng, rồi `off`, rồi có vnHoliday). `DayEvents` ở đây KHÔNG có `userEvents` (UserEvent là model app dùng Hive/freezed, không thể nằm trong pure Dart package) — app gộp thêm ở bước 7. Sự kiện âm của app chỉ khớp tháng chính (`!isLeapMonth`), tương tự `firstMonth` của D005. Sự kiện nhiều ngày khớp theo "ngày bắt đầu = hôm nay − k" nên vắt qua tháng/năm vẫn đúng. `YearOverrides` parse chấp nhận `version` số thực (JS), bỏ qua ngày sai định dạng và key lạ (`_note`); ngày là `DateTime.utc`.
- Lý do: pure Dart, không phụ thuộc Flutter/Hive; giữ đúng công thức plan.
- Hệ quả: asset `assets/overrides.json` vẫn ở root repo (test đọc `../../assets/overrides.json`); khi làm bước 5/6 phải đưa vào `apps/kade` (Flutter chỉ bundle asset trong thư mục project) và cập nhật `docs/setup-google.md` nếu có nhắc đường dẫn.

## 2026-09-10 — D021 — Chốt danh sách sự kiện: thêm Giao thừa, giữ đủ 22 kỷ niệm, phân biệt bằng `kind` + `type`
- Bởi: user ("lấy thêm ngày trước 1/1 để đánh dấu giao thừa"; "lấy hết"; "cần phân biệt rõ lễ nào của âm, nào của dương")
- Quyết định: (1) `Event.offsetDays` (mặc định 0): ngày bắt đầu = ngày neo + offsetDays; sự kiện mới `giao-thua` (vnHoliday, âm, neo 1/1, offsetDays −1, 1 ngày) → luôn là 29 hoặc 30 tháng Chạp; `tet` giữ mùng 1–3. (2) `vnMemorials` giữ nguyên 22 mục đã đề xuất (D019). (3) Phân biệt hiển thị dựa trên 2 field có sẵn: `kind` (nghỉ / kỷ niệm / quốc tế) và `type` (âm / dương) — UI bước 6 phải hiện rõ: màu/badge khác cho `vnHoliday` vs `vnMemorial`, và ký hiệu âm/dương (vd. "ÂL"/"DL" hoặc icon) cạnh mỗi sự kiện. Gộp "Năm mới 1/1" vào "Tết Dương lịch" giữ nguyên (user không phản đối; là sự kiện dương).
- Lý do: theo yêu cầu user; Giao thừa không có ngày cố định (tháng Chạp 29/30 ngày) nên cần offset từ mùng 1.
- Hệ quả: `giao-thua` là vnHoliday → `isOffDay` true ngày trước Tết (thực tế lịch nghỉ Nhà nước luôn gồm ngày này). Test cố định: 05/02/2027, 30/01/2014.

## 2026-09-10 — D022 — Kiến trúc bước 5: remote config trong `apps/kade`
- Bởi: agent
- Quyết định: `lib/core/env.dart` đọc `KADE_CONFIG_URL`/`KADE_WEB_CLIENT_ID` bằng `String.fromEnvironment` (từ `--dart-define-from-file=../../dart_defines.json`); `lib/core/strings.dart` gom text UI; `lib/data/local/hive_boxes.dart` mở box `remote_config` (String) + `settings`; `lib/data/remote/remote_config.dart` = `RemoteConfigRepository` (loadLocal: cache → asset → rỗng; fetch: GET timeout 5s, so `version` với cache, lưu `json|version|fetchedAt`, chỉ tự fetch khi quá 24h, `force` bỏ qua; nhận HTML → báo lỗi deploy "Anyone"); `remote_config_provider.dart` = `AsyncNotifier` + `remoteConfigRepositoryProvider` override trong `main()` (DI qua Riverpod override, test override bằng MockClient + Hive temp). Tự fetch nền lúc start nếu quá 24h (plan §3.1). `SettingsScreen` là home tạm (bước 6 thay bằng MonthView) với nút "Kiểm tra cập nhật" + SnackBar kết quả. Asset `apps/kade/assets/overrides.json` khai báo trong pubspec.
- Lý do: pure Dart repo test được không cần Flutter binding; provider override là cách DI không codegen của Riverpod; `AsyncNotifier` cho phép UI `when(loading/error/data)`.
- Hệ quả: MonthView (bước 6) `ref.watch(remoteConfigProvider)` → lấy `overrides` truyền vào `resolveMonth`, cache tháng invalidate khi state đổi. Chưa có nút trong UI để xóa cache (không cần).

## 2026-09-10 — D023 — Kiến trúc bước 6: resolveMonth cấp app, MonthView/DayDetail/Converter, go_router tối thiểu
- Bởi: agent
- Quyết định: (1) `lib/data/month_provider.dart`: `DayCell{info: DayInfo, appEvents, isOffDay}` (chưa có `userEvents`, chừa chỗ bằng comment — bước 7 thêm field + watch provider user events), `MonthData` (map `DateTime.utc` → `DayCell`), `overridesProvider` = `remoteConfigProvider.select(overrides)` (rỗng khi đang load), `monthProvider = Provider.family<MonthData, (int, int)>` (cache theo tháng, tự tính lại khi overrides đổi), `dayCellProvider` đi qua cache tháng. (2) `lib/core/event_style.dart`: `kindColor` (nghỉ lễ đỏ `C62828`, kỷ niệm cam `EF6C00`, quốc tế xanh `1565C0`), nhãn `EventTag` "ÂL"/"DL" nền màu kind (D021); ô nghỉ nền `colorScheme.errorContainer`, hôm nay viền `primary`, mùng 1 hiện "1/M" ("1/MN" nếu nhuận), chú giải dưới lưới. (3) Lưới tháng = Column/Row `Expanded` (không GridView) để vừa màn hình; tuần bắt đầu Thứ Hai; ô trống cho ngày ngoài tháng. Đổi tháng = `context.go('/YYYY/MM')` (URL là nguồn sự thật → reload giữ tháng). Picker tháng dương/âm là `AlertDialog` tự viết (`month_picker.dart`), picker âm liệt kê tháng nhuận như một chip riêng "5 nhuận" (không checkbox). (4) `DayDetail`: thần của ngày = `thanOfDay(chiIndexOfMonth(lunar.month), chi.indexOf(canChiDay.split(' ').last))` — không cần export JD từ engine. Đổi ngày ±1 bằng `pushReplacement` để giữ stack về MonthView; mở thẳng URL thì nút Quay lại `go` về tháng chứa ngày. (5) Converter là `StatefulWidget` thuần (không Riverpod), `initialDate` optional cho test; lỗi âm → dương: thử `lunarToSolar(1/m/y nhuận)` để phân biệt "năm không có tháng nhuận đó" với "ngày không tồn tại". (6) Router: `StatefulShellRoute.indexedStack` 3 branch (Lịch `/:year/:month`, `/convert`, `/settings`) — giữ tháng khi chuyển tab; `/d/:date` là route gốc (`parentNavigatorKey`) khai báo TRƯỚC shell để không bị `/:year/:month` bắt; `/` và path sai → redirect tháng hiện tại. `createRouter({initialLocation})` cho test, `appRouter` cho app; `KadeApp({router})`. (7) Thêm `flutter_localizations`, `locale: vi` để `showDatePicker` tiếng Việt. (8) Giữ hash URL mặc định của Flutter web (`/#/2027/02`); `usePathUrlStrategy` + cấu hình host để bước 14.
- Lý do: URL-driven month là cách rẻ nhất đạt §4.8 mục 2; StatefulShellRoute là cách go_router chuẩn để giữ state tab; Column/Row Expanded tránh overflow trong test 800×600 và điện thoại; tách `event_style` để MonthView và DayDetail dùng chung một quy ước màu/nhãn.
- Hệ quả: bước 7 sửa `DayCell` + `monthProvider` (thêm userEvents), bước 8 thêm branch Upcoming vào `AppShell`, bước 14 đổi URL strategy + responsive + phím tắt. Test widget bước 6 dùng `test/test_app.dart` (`FakeRemoteConfig` extends `RemoteConfigNotifier`, không Hive → không cần `runAsync`).

## 2026-09-10 — D024 — Commit message không có dòng đánh dấu agent
- Bởi: user
- Quyết định: mọi agent KHÔNG tự thêm `Co-Authored-By:`, "Generated with …" hay marker tương tự vào commit message / PR. Ghi vào `AGENTS.md` §3.
- Lý do: yêu cầu của user cho toàn bộ repo.
- Hệ quả: hướng dẫn attribution mặc định của tool (nếu có) bị bỏ qua trong repo này.

## 2026-09-10 — D025 — Kiến trúc bước 7: UserEvent freezed, lưu Hive dạng JSON, tombstone, khớp leapRule
- Bởi: agent
- Quyết định: (1) `lib/data/models/user_event.dart`: `UserEvent` là freezed class đúng field plan §2.4 + `LeapMonthRule {firstMonth, secondMonth, both}`; `CalendarType` dùng lại của `calendar_data`; JSON qua json_serializable (enum theo tên, DateTime ISO-8601 UTC). Generated `*.freezed.dart`/`*.g.dart` bị gitignore (đã có sẵn trong `.gitignore` root) → sau khi clone/pull phải chạy `dart run build_runner build` trong `apps/kade`. (2) Hive: box `user_events` là `Box<String>`, key = id, value = `jsonEncode(e.toJson())` — KHÔNG dùng TypeAdapter/hive_ce_generator. Đổi schema sau này = đổi JSON (json_serializable default/nullable) + migration đọc-ghi lại, không cần typeId. (3) `UserEventRepository` chỉ `all/get/put/putAll`, không xóa cứng. `UserEventsNotifier` (Riverpod `Notifier<List<UserEvent>>`, state gồm cả tombstone) có `create` (uuid v4, `createdAt = updatedAt = now` UTC), `update` (`updatedAt = now`), `remove` (`deletedAt = updatedAt = now`, D007). `activeUserEventsProvider` lọc tombstone + sắp tháng/ngày/tên; `userEventByIdProvider`. Purge tombstone > 90 ngày "đã sync" → bước 12 (chưa có sync nên chưa purge). (4) Khớp ngày `lib/data/user_event_match.dart` (pure): duration k ngày như `eventsOn` của calendar_data; âm lịch theo D005: tháng nhuận chỉ khớp khi rule `secondMonth`/`both`; tháng chính khớp trừ khi rule `secondMonth` VÀ năm đó có tháng nhuận cùng số (`leapMonthOf`, `lib/core/lunar_utils.dart`); `year != null` → chỉ năm đó. (5) `DayCell.userEvents`; `monthProvider` watch thêm `activeUserEventsProvider` → thêm/sửa/xóa là cache tháng tính lại. (6) UI: DayDetail có mục "Sự kiện cá nhân" + "+ Thêm sự kiện" (`/events/new?date=`); form `/events/new`, `/events/:id` (route gốc đè shell, `UserEventEditScreen` tra id); danh sách `/events` mở từ Cài đặt → "Sự kiện của tôi" (plan §5.1, không vào bottom nav); MonthView ô có nhãn ÂL/DL màu tự chọn (8 màu `userEventColors`, `colorIndex`); form: tên bắt buộc, dương/âm, ngày/tháng/năm + "Lặp hàng năm" (year null), rule nhuận chỉ khi âm (một lần: không có "Cả hai"), số ngày, ghi chú, màu; validate ngày tồn tại khi có năm. `remindBeforeDays` có trong model nhưng chưa có trong form (bước 16). (7) Test widget: box in-memory `Hive.openBox(bytes: Uint8List(0))` (vẫn cần `Hive.init` 1 lần) → không IO, không cần `runAsync`; `testApp()` giờ là async.
- Lý do: JSON-in-Hive tránh codegen adapter và trùng format với SyncEnvelope/Export (D004); freezed theo D003; giữ tombstone trong state để bước 9/12 dùng thẳng; match tách pure để test nhanh 2025 nhuận tháng 6.
- Hệ quả: bước 9 `SyncEnvelope.events = repo.all()` (kể cả tombstone); bước 12 merge theo `updatedAt` rồi `putAll`; bước 16 thêm `remindBeforeDays` vào form. Đổi field `UserEvent` → theo AGENTS §3 (DECISIONS + migration + test).

## 2026-09-10 — D026 — Kiến trúc bước 8: "Sắp tới" quét cache tháng, 4 lớp lưu box settings
- Bởi: agent
- Quyết định: (1) `lib/data/models/event_layer.dart`: `EventLayer {vnHoliday, vnMemorial, international, personal}` (3 kind app + cá nhân, plan §3.6 "4 lớp"). (2) `lib/data/settings_provider.dart`: `settingsBoxProvider` (`Box<dynamic>` `settings`, override trong `main()`), `LayersNotifier` lưu key `layers` = list tên enum, mặc định bật hết; `toggle()` ghi ngay. (3) `lib/data/upcoming_provider.dart`: `todayProvider` (0h UTC theo y/m/d máy, tính lúc tạo — chưa tự đổi qua nửa đêm; test override), `upcomingProvider` quét `upcomingWindowDays = 60` ngày kể cả hôm nay qua `monthProvider` (cache, đã có userEvents), chỉ giữ ngày có sự kiện thuộc lớp bật; sự kiện nhiều ngày chỉ hiện ở ngày bắt đầu (kiểm bằng "không có trong ô ngày hôm trước"), hoặc ở "Hôm nay" nếu đang diễn ra. (4) `UpcomingScreen` (`/upcoming`): 4 `FilterChip` + danh sách gom theo ngày, header "Hôm nay / Ngày mai / Còn N ngày · Thứ, dd/mm/yyyy · d/m ÂL", dòng = nhãn ÂL/DL màu + tên + lớp (+ "N ngày"), tap → DayDetail. (5) Bottom nav theo plan §5.1: [Lịch] [Sắp tới] [Đổi ngày] [Cài đặt] (branch index 1). (6) Lớp hiển thị CHỈ lọc "Sắp tới" (đúng chữ plan §3.6); MonthView/DayDetail vẫn hiện hết. Mục "Cài đặt → Lớp hiển thị" (plan §5.1) chưa làm — chip trên màn Sắp tới đã đủ; nếu user muốn lớp áp cho cả lịch tháng thì ghi DECISIONS mới rồi cho `monthProvider`/`DayTile` đọc `layersProvider`.
- Lý do: tận dụng cache tháng có sẵn thay vì resolveDay riêng; settings box đã mở từ bước 5; chip trên chính màn hình là nơi user cần nhất.
- Hệ quả: bước 14 (panel phải web) dùng lại `upcomingProvider`; bước 16/17 (notification, widget) đọc `upcomingProvider`/`layersProvider` cho "sự kiện hôm nay"; nếu app mở qua nửa đêm thì cần `ref.invalidate(todayProvider)` khi resume (làm ở bước 13 cùng "app resume" hoặc bước 16).

## 2026-09-10 — D027 — Import JSON ghi đè theo id, `updatedAt = now`; N báo user = sự kiện còn hiệu lực
- Bởi: agent (theo prompt bước 9 của user)
- Quyết định: (1) Import = `UserEventRepository.putAll` ghi đè theo `id`, KHÔNG so `updatedAt` với bản local — để "export → xóa hết → import → giống hệt" đúng dù local đang giữ tombstone mới hơn. (2) Mọi bản import nhận `updatedAt = now` (UTC) để bước 12 (merge theo `updatedAt`, D007) không bị bản cũ trên Drive đè lại; `createdAt`, `deletedAt` giữ nguyên từ file (tombstone trong file vẫn được nhập để sync mang đi). (3) Thực hiện qua `UserEventsNotifier.importAll(events, {now})`: putAll rồi `state = repo.all()` (tương đương invalidate `userEventsProvider`) → `activeUserEventsProvider`, cache tháng, "Sắp tới" tự tính lại. (4) Số N trong "Nhập N sự kiện từ file?" / "Đã xuất N" / "Đã nhập N" = `SyncEnvelope.activeCount` (không tính tombstone) — user không thấy tombstone nên không đếm.
- Lý do: tiêu chí verify §6 bước 9; tránh mất dữ liệu khi sync; số đếm khớp với những gì user thấy trong "Sự kiện của tôi".
- Hệ quả: bước 12 coi import như một lần sửa (bản local mới nhất). Không có merge khi import; user được cảnh báo "Sự kiện trùng id sẽ bị ghi đè".

## 2026-09-10 — D028 — Kiến trúc bước 9: SyncEnvelope freezed, FileIo bọc file_picker 12, mục "Sao lưu"
- Bởi: agent
- Quyết định: (1) `lib/data/models/sync_envelope.dart`: `SyncEnvelope` freezed + json đúng plan §2.5 (`schema` mặc định `currentSchema = 1`, `exportedAt` ISO UTC, `deviceId`, `events` = `UserEventRepository.all()` kể cả tombstone); `encode()` JSON thụt lề 2 khoảng; `fileName(now)` = `kade_events_YYYY-MM-DD.json` theo ngày máy; `parse(text)` trả sealed `EnvelopeParse` (`EnvelopeOk` | `EnvelopeError(message)` tiếng Việt: JSON hỏng / không phải object, thiếu `events`, sự kiện sai định dạng / `schema` khác 1) — không throw ra UI. (2) `deviceIdProvider` (`lib/data/settings_provider.dart`): uuid v4 sinh một lần, lưu box settings key `deviceId`. (3) `lib/platform/file_io.dart`: interface `FileIo { pickJson(); saveJson(name, content) }`; bản thật `FilePickerFileIo` dùng `file_picker` ^12.2.0 (`FilePicker.pickFile(type: custom, allowedExtensions: ['json'])` + `readAsBytes()`; `FilePicker.saveFile(fileName, bytes, mimeType: application/json)`); `fileIoProvider` override trong `main()`, test override `FakeFileIo` (trong `test/test_app.dart`, mặc định cho mọi `testApp`/`testOverrides`). Không viết fallback anchor riêng: `file_picker_web` đã tải qua anchor bằng `package:web` (E015). (4) UI: `_BackupSection` trong `SettingsScreen` ngay sau "Sự kiện của tôi": 2 `OutlinedButton` key `backup-export` / `backup-import`; không watch provider lúc build (test cũ chỉ override remote config vẫn chạy); lỗi plugin khi chọn/lưu → SnackBar "Không đọc được file (…)" / "Không xuất được file (…)". (5) `testTall` chuyển từ `user_events_test.dart` sang `test/test_app.dart` để dùng chung.
- Lý do: một serializer cho Export/Import và Drive (D004); tách FileIo để UI/test không phụ thuộc plugin và không đụng dart:io/dart:html (plan §4.7).
- Hệ quả: bước 12 dùng lại `SyncEnvelope.encode()/parse()` cho file Drive và `deviceIdProvider`; đổi schema → tăng `currentSchema` + `parse` đọc nhiều phiên bản.

## 2026-09-10 — D029 — Kiến trúc bước 11: `GoogleAuth` bọc google_sign_in 7, luồng web ≠ Android, cờ `googleSignedIn`
- Bởi: agent
- Quyết định: (1) `lib/data/sync/google_auth.dart`: interface `GoogleAuth { isConfigured, supportsAuthenticate, userChanges, init(restore), signIn(), signOut(), accessToken({interactive}) }` + bản thật `GoogleSignInAuth` trên google_sign_in 7.2.0 (google_sign_in_web 1.1.3, google_sign_in_android 7.2.17); `googleAuthProvider` override trong `main()`, test dùng `FakeGoogleAuth` (`test/test_app.dart`, mặc định cho mọi `testApp`/`testOverrides`). Scope duy nhất `driveAppDataScope` (D007). (2) `initialize()`: web `clientId = Env.webClientId` (thay meta tag trong index.html để client ID vẫn đi qua dart_defines — plan §4.4 đọc theo API mới), `serverClientId` null (web assert); Android `serverClientId = Env.webClientId` (không dùng google-services.json), `clientId` bị bỏ qua. Thiếu `KADE_WEB_CLIENT_ID` → `isConfigured = false`, mục Đồng bộ chỉ hiện cảnh báo (AGENTS §7). (3) Luồng Android: nút app "Đồng bộ với Google" → `authenticate(scopeHint: [drive.appdata])` → `authorizationForScopes` (im lặng) → thiếu thì `authorizeScopes` ngay trong cùng thao tác. Luồng web: `supportsAuthenticate()` false → nút GIS `renderButton` qua `lib/platform/sign_in_button.dart` (conditional import `dart.library.js_interop`, stub ngoài web; cần `google_sign_in_web` là dependency trực tiếp) → sự kiện `authenticationEvents` → hiện email + nút "Cấp quyền Drive" (popup phải xuất phát từ thao tác user — `authorizationRequiresUserInteraction`). (4) `lib/data/sync/auth_provider.dart`: `AuthState{configured, user, driveGranted, busy, error}`, `AuthNotifier` (`signIn`, `driveToken({interactive})`, `signOut`); cờ `googleSignedIn` trong box settings bật khi có user, tắt khi đăng xuất; lúc start `init(restore: cờ)` → `attemptLightweightAuthentication` (Android khôi phục im lặng, web One Tap/FedCM — kết quả về qua stream). `driveGranted` chỉ là trạng thái phiên: web không giữ token qua reload (GIS cache RAM, ≤ 1h) → mỗi phiên web cần 1 click "Cấp quyền Drive"/"Đồng bộ ngay" trước sync; Android token tự làm mới. (5) Lỗi: `GoogleSignInException.canceled` → im lặng; mã khác → hiện "(code: description)" để chẩn đoán SHA-1/package/origin (E002).
- Lý do: google_sign_in 7 tách authentication/authorization và web bắt buộc nút GIS (E003); tách interface để test không cần plugin; giữ quy tắc không hardcode ID (AGENTS §7).
- Hệ quả: bước 12 lấy token qua `ref.read(authProvider.notifier).driveToken()` (im lặng, null → bỏ qua sync); bước 13 xử lý 401/hết hạn bằng `driveToken(interactive: true)` gắn với nút "Đồng bộ ngay" trên web và `clearAuthorizationToken` khi 401. Android minSdk 24 (= mặc định Flutter 3.44, không đổi). `docs/setup-google.md` B.3/B.4 vẫn đúng; B.5 "Kiểm tra nhanh" mô tả nút cũ → cập nhật khi verify.

## 2026-09-10 — D030 — Kiến trúc bước 12: `sync()` qua googleapis Drive v3 sau `DriveStore`, merge/purge pure, "Đồng bộ ngay" thay "Cấp quyền Drive"
- Bởi: agent
- Quyết định: (1) `lib/data/sync/drive_store.dart`: interface `DriveStore { find(token) → RemoteFile?{id, content}; create(token, content) → id; update(token, id, content) }`; bản thật `DriveApiStore` dùng package `googleapis` ^17.0.0 (stack D003) qua `http.BaseClient` gắn `Authorization: Bearer <token>`: `files.list(spaces: appDataFolder, q: name = 'kade_events.json')` (nhiều file cùng tên → lấy `modifiedTime` mới nhất), tải `files.get(alt=media)`, `create`/`update` multipart (`parents: [appDataFolder]`, mimeType application/json). Lỗi API → `DriveException(status, message)` (401 để bước 13 xin lại token). `driveStoreProvider` mặc định bản thật (http chạy cả web lẫn Android), test override `FakeDriveStore` (test_app.dart, mặc định cho `testOverrides`). (2) `lib/data/sync/merge.dart` pure: `mergeEvents(local, remote)` đúng plan §3.10 (chỉ 1 bên → lấy; cả 2 → `updatedAt` lớn hơn; bằng → local; tombstone là 1 bản), `purgeTombstones(events, now, ttl = 90 ngày)`, `sameEvents`, kết quả sắp theo id. (3) `lib/data/sync/sync_provider.dart`: `SyncNotifier.sync({interactive, now})` = `AuthNotifier.driveToken` (null → `noAuth`) → `find` → parse (file hỏng / schema lạ → `failed`, KHÔNG ghi đè) → merge + purge → khác local ⇒ `UserEventsNotifier.replaceAll(merged)` (ghi nguyên trạng `updatedAt`, xóa cứng key đã purge qua `UserEventRepository.replaceAll` — ngoại lệ duy nhất của "không xóa cứng" D025, theo plan §3.5) → khác remote hoặc chưa có file ⇒ `create`/`update` `SyncEnvelope(deviceId, events: merged)` → lưu `lastSyncAt` (box settings, ISO) → `SyncResult{synced|noAuth|busy|failed, changedLocal, uploaded}`. Không upload khi không đổi; đang chạy → `busy`. (4) UI mục Đồng bộ Google: dòng "Đồng bộ lần cuối" + nút "Đồng bộ ngay" (`sync(interactive: true)` → trên web popup xin quyền Drive nằm trong chính click này) thay nút "Cấp quyền Drive" của bước 11; SnackBar "Đã đồng bộ…" / "nhận N thay đổi từ Drive" / lỗi; lỗi sync hiện dưới mục. (5) Trigger tự động (start nếu đã đăng nhập, debounce 5s sau sửa, resume > 15 phút, sau đăng nhập) và xử lý 401 (`clearAuthorizationToken` + xin lại) → bước 13. Purge chấp nhận rủi ro máy > 90 ngày không sync có thể "hồi sinh" bản sống (plan §3.5).
- Lý do: googleapis lo multipart/alt=media và là stack đã chốt; tách `DriveStore` để test sync không cần mạng; merge pure để test 4 case; gộp cấp quyền web vào "Đồng bộ ngay" cho đỡ một click.
- Hệ quả: bước 13 gọi `ref.read(syncProvider.notifier).sync()` (im lặng) từ trigger và `sync(interactive: true)` từ nút; §4.8 mục 4–5 verify bằng 2 trình duyệt / máy cùng tài khoản. Đổi format file Drive = đổi `SyncEnvelope` (D004/D028).

## 2026-09-10 — D031 — Chạy hết plan không dừng chờ verify tay; test tay gom cuối theo phase × Web/Android
- Bởi: user ("session khác sẽ tiếp tục để hết toàn bộ plan… sau cùng t sẽ ngồi test thủ công toàn bộ, chia theo phase và mobile/web")
- Quyết định: Từ bước 13, agent làm tuần tự 13 → 18; mỗi bước verify tự động (analyze, test, build web + apk) rồi commit, KHÔNG dừng chờ user chạy thật. Mục test tay của từng bước ghi vào `docs/manual-test.md` (bảng theo Phase, cột Web / Android, kèm lỗi hay gặp) thay cho PROGRESS "Cần user làm". Trạng thái mới trong bảng PROGRESS: `🧪` = agent xong + test tự động pass, chờ test tay cuối; chỉ ✅ sau khi user test tay báo ok. Chỉ ⏸ khi thiếu thứ user phải cung cấp để code tiếp (hosting/origin bước 15, keystore/Play bước 18) và vẫn làm tiếp bước độc lập. Lựa chọn kỹ thuật thuần (hash vs path URL, GitHub vs Cloudflare Pages…) → agent tự chọn cách đơn giản, ghi DECISIONS, không hỏi. Prompt chuyển giao: `docs/prompts/handover.md`.
- Lý do: user chưa rảnh test từng bước; gom test một lượt cuối hiệu quả hơn.
- Hệ quả: bước 12 ⏸ → 🧪 (mục verify §4.8 4–5 chuyển sang manual-test.md Phase 2, các mục Android của Phase 1–2 cũng ⬜ ở đó). AGENTS.md §2/§3/§4 sửa theo. PROGRESS "Cần user làm" chỉ còn việc console/keystore.

## 2026-09-10 — D032 — Kiến trúc bước 13: `SyncTrigger` nghe auth + sự kiện + vòng đời; 401 bỏ token rồi thử lại đúng 1 lần; "Xóa dữ liệu trên Drive"
- Bởi: agent
- Quyết định: (1) `lib/data/sync/sync_trigger.dart`: `SyncTrigger` trong `syncTriggerProvider` (Provider thường, giữ sống), tạo lúc app start bởi `AppLifecycle` (ConsumerStatefulWidget + `WidgetsBindingObserver` bọc MaterialApp trong `main.dart`). `ref.listen(authProvider)`: xuất hiện user (khôi phục phiên / đăng nhập) hoặc `driveGranted` false→true, không `busy` → `sync()` im lặng. `ref.listen(userEventsProvider)`: đổi (tạo/sửa/xóa/nhập file) → `Timer` 5s (`syncDebounce`, mỗi lần đổi đếm lại) → `sync()`; bỏ qua khi chưa đăng nhập (không hẹn giờ) hoặc `syncProvider.running` (để `replaceAll` của chính sync không gây sync lặp). `onPause/onResume`: mốc rời foreground chỉ ghi ở lần chuyển resumed→khác (Flutter phát hidden/inactive ngay trước resumed, E017); resume sau ≥ 15 phút (`syncResumeAfter`) → sync; resume qua ngày → `ref.invalidate(todayProvider)` (plan §5.6). `clockProvider` (mặc định `DateTime.now`) để test giả giờ. (2) `SyncNotifier.sync`: đặt `running` TRƯỚC khi xin token → trigger nghe auth đổi trong lúc xin quyền thấy busy, không chạy chồng; `DriveException 401` → `AuthNotifier.clearToken` (`authorizationClient.clearAuthorizationToken`, `driveGranted` về false) → `driveToken(interactive: như lần gọi)` → có token mới thì chạy lại đúng 1 lần; không có → `lastError` "Phiên Google hết hạn — bấm Đồng bộ ngay"; 401 lần nữa → báo "Drive 401". `noAuth` giữ nguyên `lastError` cũ. (3) `deleteRemote()` (plan §3.10 "Xóa dữ liệu trên Drive"): find → `files.delete` → xóa `lastSyncAt` → `signOut`; nút TextButton + dialog xác nhận trong mục Đồng bộ; local giữ nguyên, trả chuỗi lỗi hoặc null. (4) Web: có user nhưng không có token im lặng → trigger chỉ được `noAuth`, KHÔNG popup; mỗi phiên web user bấm "Đồng bộ ngay" một lần, sau đó sửa sự kiện tự sync trong ≤ 1h.
- Lý do: nghe provider thay vì gọi trigger rải rác trong UI → mọi đường sửa (kể cả import bước 9) đều được phủ; `running` sớm là cách rẻ nhất tránh race nút ↔ trigger; thử lại 1 lần để không lặp popup.
- Hệ quả: `GoogleAuth.clearToken`, `DriveStore.delete` vào interface (Fake trong test_app.dart thêm `clearedTokens`, `tokenAfterClear`, `badTokens`, nhớ token đã cấp tương tác như cache thật; `sendLifecycle()` giả pause/resume). `authProvider` giờ tạo lúc app start (init + `attemptLightweightAuthentication` chạy ngay khi mở app nếu có cờ, không đợi vào Cài đặt). Bước 16/17 nối "sau sync / sau sửa / resume" vào cùng chỗ (listener trong `SyncTrigger` hoặc provider riêng nghe `userEventsProvider` + `syncProvider.lastSyncAt`).

## 2026-09-10 — D033 — Kiến trúc bước 14: giữ hash URL + GitHub Pages; `?lunar=1` điều hướng theo mùng 1; DayDetail dialog chỉ khi mở từ trong app; rail ≥ 600; hero card + `TodayCardData`
- Bởi: agent (lựa chọn kỹ thuật thuần theo D031)
- Quyết định: (1) Hosting bước 15 = GitHub Pages (miễn phí, cùng repo) → KHÔNG `usePathUrlStrategy`, giữ hash URL `/#/2027/02` (GitHub Pages không rewrite; F5 ở URL sâu vẫn chạy, không cần 404.html). (2) `/YYYY/MM?lunar=1` = đang duyệt theo tháng âm: `lunar_utils.shiftLunarMonth(y, m, ±1)` — sau = tháng âm kế của tháng âm có mùng 1 muộn nhất trong tháng dương, trước = tháng âm liền trước của mùng 1 sớm nhất; tháng dương không có mùng 1 (tháng 2 đôi khi) → tháng âm chứa ngày 1 (sau = tháng kế, trước = chính nó) → luôn đổi tháng dương, không cần state ngoài URL. Picker tháng âm bật cờ; picker dương / "Hôm nay" tắt; nút "Tháng âm" tô nền khi bật. (3) `/d/:date` dùng `pageBuilder`: `DialogPage` (bọc `DialogRoute`, `Dialog` ≤ 720×820) khi bề rộng ≥ 1024 VÀ `state.extra == dayDetailFromApp` (đặt bởi `openDay()` / `pushReplacement` ◀ ▶ khi `canPop`); mở thẳng URL (F5) không có extra → trang riêng, vì go_router dựng stack từ URL nên dưới dialog sẽ trống. (4) `AppShell`: < 600 `NavigationBar`, ≥ 600 `NavigationRail` (plan §4.2 không nói nav cho ≥ 600; rail là cách chuẩn Material). `MonthViewScreen` chọn body theo `layoutOf(MediaQuery width)` (`core/breakpoints.dart`: 600 / 1024): wide = Row 65/35 (`MonthCalendar` + `TodayCard` + tiêu đề "Sắp tới" + `UpcomingList(compact)`), medium = Column 3:2 (lịch trên, `UpcomingList(compact)` dưới), compact = lịch. `UpcomingList` tách khỏi `UpcomingScreen`; compact = không chip, không phụ đề. (5) `lib/data/today_card.dart`: `TodayCardData`/`CardEvent` + `toJson` (date, weekday, solar/lunar, canChi, isOffDay, ≤ 3 events với màu ARGB) — bước 17 dùng lại cho 35 ngày widget; `todayCardProvider` theo `todayProvider` + `dayCellProvider`. (6) Phím: `CallbackShortcuts` + `Focus(autofocus)` chỉ trong `MonthViewScreen` (← → `_shift`, T hôm nay) và `DayDetailScreen` (Esc `_back`) — không đặt ở shell để không nuốt phím của TextField tab Đổi ngày. (7) Cảnh báo web một lần: `platformIsWebProvider` (kIsWeb, test override) + `WebNoticeNotifier` (cờ `webNoticeDismissed` box settings) → `MaterialBanner` đầu MonthView, nút "Bật đồng bộ" (→ /settings) / "Đã hiểu". (8) PWA: manifest name "Kade — Lịch âm dương", short_name Kade, theme `#C62828`, background trắng, `orientation: any`, lang vi; index.html lang vi + description + theme-color; icon giữ mặc định Flutter (repo chưa có logo). `MonthViewScreen` dùng `todayProvider` thay `DateTime.now()` để hôm nay đổi khi resume (D032). `flutter build web --wasm` chạy được (không bắt buộc).
- Lý do: hash URL bỏ hẳn phụ thuộc hosting; điều hướng tháng âm suy từ tháng dương giữ URL là nguồn sự thật (D023); `extra` là cách rẻ nhất phân biệt "có trang bên dưới" mà không đổi scheme URL plan §4.1; rail cho tablet/desktop có chỗ vào Đổi ngày/Cài đặt.
- Hệ quả: `monthPath(y, m, {lunar})`, `openDay(context, date)` thay `context.push(dayPath)` ở MonthView/Sắp tới/hero. Test responsive dùng `setViewport()` (test_app.dart); mặc định 800×600 giờ là layout medium (rail + Sắp tới gọn dưới lịch) → assert text trong lịch phải scope `MonthCalendar` (E018). Bước 15: `--base-href /<repo>/`, origin `https://<user>.github.io`. Bước 17: `TodayCardData.toJson` là schema `days_json`.

## 2026-09-10 — D034 — Bước 15: GitHub Actions deploy Pages, base-href theo tên repo, dart-define từ secrets, test chặn deploy
- Bởi: agent (lựa chọn kỹ thuật thuần theo D031; hosting đã chốt GitHub Pages ở D033)
- Quyết định: `.github/workflows/deploy-web.yml`: trigger push `main` + `workflow_dispatch`; `subosito/flutter-action@v2` pin `3.44.5` stable (cache); `dart pub get` ở root (workspace) → `dart run build_runner build` + `flutter test --timeout 90s` trong `apps/kade` → `flutter build web --release --base-href "/${{ github.event.repository.name }}/" --dart-define=KADE_CONFIG_URL=${{ secrets.KADE_CONFIG_URL }} --dart-define=KADE_WEB_CLIENT_ID=${{ secrets.KADE_WEB_CLIENT_ID }}` → `upload-pages-artifact@v3` (`apps/kade/build/web`) → job `deploy` với `deploy-pages@v4` (permissions `pages: write`, `id-token: write`; concurrency group `pages`). Site `https://khanq91.github.io/Kade/` (repo `Khanq91/Kade`, GitHub hạ chữ thường tên user trong domain). Build JS (không `--wasm`). Hướng dẫn user ở `docs/setup-google.md` phần C (C.1 Pages Source = GitHub Actions, C.2 secrets, C.3 origin `https://khanq91.github.io`, C.4 chạy, C.5 lỗi hay gặp).
- Lý do: tên repo động → đổi tên repo không phải sửa workflow; test đỏ chặn deploy bản hỏng; Actions deploy không chạy Jekyll nên không cần `.nojekyll`; wasm không cần cho GIS/google_sign_in_web và Pages không set COOP/COEP.
- Hệ quả: ⏸ chờ user (Pages + 2 secrets + origin); custom domain sau này → đổi `--base-href "/"`. Secrets trống → app vẫn chạy, tắt tính năng tương ứng (AGENTS §7). Bước 16–18 không phụ thuộc, làm tiếp.

## 2026-09-10 — D035 — Kiến trúc bước 16: `buildReminders` pure, `Notifications` bọc flutter_local_notifications 22, `ReminderScheduler` nghe sự kiện + cài đặt, xin quyền lúc bật nhắc
- Bởi: agent
- Quyết định: (1) `lib/data/reminders.dart`: `buildReminders(events, now, holidayRemindDays, horizonDays 90, holidays = vnHolidays)` quét từng ngày từ hôm nay (theo giờ máy) 90 ngày: sự kiện cá nhân có `remindBeforeDays` (khớp qua `userEventsOn` → leapRule D005, `both` cho 2 lần trong năm nhuận) và `vnHolidays` (qua `eventsOn` của calendar_data), chỉ NGÀY ĐẦU của sự kiện nhiều ngày (không có ở ngày trước), `fireAt = DateTime(y, m, d − N, 8)` giờ máy, bỏ mốc ≤ now, sắp theo fireAt. `Reminder{id, title, body "Còn N ngày · Thứ, dd/mm/yyyy (d/m ÂL)" / "Hôm nay · …", date, fireAt, payload '/d/YYYY-MM-DD'}`. Id = FNV-1a("id|YYYY-MM-DD") & 0x7fffffff (`Object.hash` không ổn định giữa các lần chạy). (2) `lib/platform/notifications.dart`: interface `Notifications{init(onSelect), requestPermission(), schedule(list)}`; `LocalNotifications` (flutter_local_notifications 22.3.0 + timezone 0.11.1): `initialize(settings: AndroidInitializationSettings('@mipmap/ic_launcher'), onDidReceiveNotificationResponse)` + `getNotificationAppLaunchDetails` (mở app từ thông báo khi đang tắt), `schedule` = `cancelAll` rồi `zonedSchedule(id, title, body, payload, scheduledDate: TZDateTime.from(fireAt, tz.UTC) — cùng mốc tuyệt đối, Android dùng epoch millis, VN không DST nên không nạp bảng tz, androidScheduleMode: inexactAllowWhileIdle, kênh 'reminders' "Nhắc sự kiện")`, `requestPermission` = `AndroidFlutterLocalNotificationsPlugin.requestNotificationsPermission()`. `NoopNotifications` cho web (plan §4.6) — v22 có `flutter_local_notifications_web` nên compile được trên web, KHÔNG cần conditional import, chỉ override provider theo `kIsWeb` trong `main()`. (3) `lib/data/reminder_scheduler.dart`: `ReminderScheduler` (Provider giữ sống, tạo ở `AppLifecycle`): `start(onSelect)` = init plugin + đặt lần đầu (không xin quyền); `ref.listen(userEventsProvider)` (gồm `replaceAll` sau sync) và `ref.listen(holidayRemindDaysProvider)` → `reschedule()`; `AppLifecycle` resume → `reschedule()`; các lần đặt xếp hàng tuần tự (`_chain`) để cancelAll/schedule không chồng; lỗi plugin chỉ `log`. Chạm thông báo → `router.go(payload)`. (4) Settings: `holidayRemindDaysProvider` (key `holidayRemindDays`, mặc định 7, options 0/1/3/7/14, 0 = không nhắc), mục "Nhắc nhở" trong Cài đặt (ẩn trên web) với DropdownButton "Nhắc lễ trước"; chọn > 0 → xin quyền ngay. Form sự kiện: `DropdownButtonFormField` "Nhắc trước" (Không nhắc / Đúng ngày / 1 / 3 / 7 / 14 ngày trước) → `remindBeforeDays` (field có sẵn D025, không đổi schema); lưu với nhắc ≠ null → xin quyền; bị từ chối → SnackBar "Chưa được phép hiện thông báo…"; web hiện helper "Chỉ nhắc trên Android". (5) Android: manifest `RECEIVE_BOOT_COMPLETED` + 2 receiver `ScheduledNotificationReceiver`/`ScheduledNotificationBootReceiver` (BOOT_COMPLETED, MY_PACKAGE_REPLACED, QUICKBOOT); `build.gradle.kts` `isCoreLibraryDesugaringEnabled = true` + `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` (README v22 yêu cầu). Không `SCHEDULE_EXACT_ALARM`.
- Lý do: pure function test được mọi nhánh lịch âm bằng engine; scheduler nghe provider như `SyncTrigger` (D032) nên import file/sync/sửa đều phủ; inexact đủ cho nhắc 08:00 và không cần quyền đặc biệt; xin quyền đúng lúc user bật nhắc theo plan §5.4.
- Hệ quả: `UserEventsNotifier.create` thêm `remindBeforeDays`. Test: `FakeNotifications` (test_app.dart, mặc định cho mọi `testApp`), `notifications:` param; viewport 600 của Cài đặt giờ không tới mục "Lịch nghỉ bù" (mục Nhắc nhở chen trước) → test dùng `testTall`. Bước 17 nối widget vào cùng chỗ (`AppLifecycle` + listener). Icon thông báo là launcher (chưa có icon đơn sắc riêng — Android có thể vẽ thành khối trắng trên status bar; đổi khi có logo).

## 2026-09-10 — D036 — Kiến trúc bước 17: widget 2x2 + 4x2 = 2 AppWidgetProvider đọc `days_json` 35 ngày; Dart đẩy qua home_widget, qua ngày bằng `scheduleWidgetUpdates`; tap → `kade://open/<route>`
- Bởi: agent
- Quyết định: (1) `lib/data/widget_data.dart`: `computeWidgetData(today, events, overrides, layers, generatedAt)` pure — `buildMonth` cho 1–2 tháng rồi lấy 35 ô từ hôm nay → `WidgetData{schema 1, generatedAt, days: [TodayCardData.toJson()]}` (sự kiện ≤ 3/ngày, lọc theo lớp đang bật của "Sắp tới"); `widgetDataProvider` gọi cùng hàm (test). (2) `lib/platform/home_widgets.dart`: interface `HomeWidgets{push(json, refreshAt), initialLaunch(), clicks}`; `AndroidHomeWidgets` (home_widget 0.9.4): `saveWidgetData<String>('days_json')` → với mỗi provider `updateWidget(qualifiedAndroidName)` + `scheduleWidgetUpdates(35 mốc 00:00:05 giờ máy)` — AlarmManager của plugin (inexact, không xin SCHEDULE_EXACT_ALARM; tự đặt lại sau reboot qua `HomeWidgetScheduledUpdateReceiver` khai trong manifest) thay cho AlarmManager tự viết; `NoopHomeWidgets` cho web/nền tảng khác (override theo `kIsWeb`/`defaultTargetPlatform` trong `main()`). (3) `lib/data/widget_updater.dart`: `WidgetUpdater` (Provider giữ sống, tạo ở `AppLifecycle`): `start(open)` = nghe `HomeWidget.widgetClicked` + `initiallyLaunchedFromHomeWidget` → `router.go(route)`; đẩy lúc start, khi `userEventsProvider` / `layersProvider` / `remoteConfigProvider.select(overrides)` đổi (nghe Notifier nguồn, KHÔNG nghe `widgetDataProvider` — E019), khi resume; tuần tự hóa như ReminderScheduler. URI widget `kade://open/d/YYYY-MM-DD` → `widgetRouteOf` lấy `uri.path`. (4) Kotlin `KadeWidgetProvider` (abstract, extends `HomeWidgetProvider`) + `KadeWidgetSmallProvider` (R.layout.widget_2x2) + `KadeWidgetWideProvider` (widget_4x2): parse `days_json` (org.json), chọn entry `date == LocalDate.now()` (giờ máy → app không mở 35 ngày vẫn đúng), RemoteViews: thứ (accent), số ngày to (đỏ nếu nghỉ), "Tháng M", "d/m âm" (+ nhuận), dòng 5 = tên sự kiện đầu (màu ARGB từ JSON) hoặc can chi ngày; 4x2 thêm cột "Sắp tới" 3 dòng "• tên · N ng" từ các ngày sau; không dữ liệu → số ngày + "Mở Kade để cập nhật"; tap root → `HomeWidgetLaunchIntent.getActivity(MainActivity, uri)`. Layout LinearLayout/TextView, nền `widget_bg` bo 16dp, màu `values/colors.xml` + `values-night/colors.xml` (dark mode, plan §5.6), text native ở `values/strings.xml`. `xml/widget_2x2_info.xml` (110×110dp, cell 2×2) / `widget_4x2_info.xml` (250×110dp, 4×2): `updatePeriodMillis` 1 800 000 (30 phút dự phòng), `previewLayout`, `resizeMode`. Manifest: 2 receiver `APPWIDGET_UPDATE` + meta-data provider, `HomeWidgetScheduledUpdateReceiver` (BOOT_COMPLETED, MY_PACKAGE_REPLACED, SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED). Hai widget riêng trong picker ("Kade · Hôm nay", "Kade · Hôm nay + Sắp tới") thay vì 1 widget tự đổi layout theo kích thước.
- Lý do: 35 ngày JSON + chọn theo giờ máy đúng plan §5.2 (không phụ thuộc job nền); scheduler sẵn của home_widget đỡ code AlarmManager + receiver riêng; 2 provider dễ hiểu hơn resize; nghe Notifier nguồn vì Riverpod 3 tính lười.
- Hệ quả: `TodayCardData.toJson` là hợp đồng Dart ↔ Kotlin (đổi field → sửa `parseDays`). Bước 18 không đụng. Test: `FakeHomeWidgets` (test_app.dart), `homeWidgets:` param; `sendLifecycle` resume → đẩy. Widget preview trong picker dùng chính layout (chữ mẫu trong XML). Chưa có icon riêng.

## 2026-09-10 — D037 — Bước 18: ký release qua `android/key.properties` có fallback debug; Play App Signing; privacy policy ở `docs/privacy.html` chép lên site bằng workflow
- Bởi: agent (phần user ⏸ theo D031)
- Quyết định: (1) `build.gradle.kts`: đọc `rootProject.file("key.properties")` (= `android/key.properties`, gitignored cùng `*.jks`/`*.keystore`; mẫu `android/key.properties.example` với `storeFile` tuyệt đối ngoài repo); có file → `signingConfigs.create("release")`, không có → `release` ký bằng `debug` để `flutter build appbundle/apk --release` và `flutter run --release` vẫn chạy trên máy chưa có keystore (đã verify: appbundle release build OK khi thiếu file). (2) Hướng dẫn user `setup-google.md` phần D: keystore `keytool -genkey` alias `kade` ngoài repo, SHA-1 release → OAuth client Android "Kade Android release", Play Console Internal testing + Play App Signing → thêm OAuth client "Kade Android play" với SHA-1 app signing key (E002), tăng `+N` versionCode, listing/Data safety/content rating, Publish consent screen. (3) Privacy policy (Play bắt buộc vì đọc email Google): `docs/privacy.html` tiếng Việt (dữ liệu trên máy + appDataFolder của chính user, không server, không analytics, cách xóa); `flutter build web` 3.44 KHÔNG copy file lạ trong `web/` nên workflow deploy-web chép `docs/privacy.html` → `build/web/privacy.html` → `https://khanq91.github.io/Kade/privacy.html`. Chưa làm icon app riêng (mặc định Flutter) — ghi trong D.6 để user thay trước Production.
- Lý do: fallback debug là cách chuẩn Flutter để không chặn build local; Play App Signing là mặc định bắt buộc cho app mới; privacy page cần URL công khai và site Pages đã có sẵn.
- Hệ quả: ⏸ chờ user (keystore, OAuth client release/play, Play Console). Nếu sau này thêm CI build AAB → cần secret keystore base64 + key.properties sinh trong workflow (chưa làm, không ai yêu cầu).

## 2026-09-10 — D038 — Workflow release-android: tag `v*` → GitHub Release kèm APK + AAB, keystore từ secret base64
- Bởi: user yêu cầu ("workflow để release apk trên github"); agent chọn cách
- Quyết định: `.github/workflows/release-android.yml`: trigger push tag `v*` + `workflow_dispatch`; ubuntu, `setup-java` temurin 17, Flutter 3.44.5, `dart pub get` → build_runner → `flutter test` → bước "Keystore" giải mã `KADE_KEYSTORE_BASE64` thành `apps/kade/android/kade-release.jks` + sinh `key.properties` (storeFile tuyệt đối theo `github.workspace`) từ `KADE_KEYSTORE_PASSWORD`/`KADE_KEY_ALIAS`/`KADE_KEY_PASSWORD`; thiếu secret → `::warning` và ký debug (nhờ fallback D037); `flutter build apk --release` + `appbundle --release` với 2 dart-define từ secrets phần C; đổi tên `kade-<tag>.apk/.aab`, `upload-artifact@v4` luôn, `softprops/action-gh-release@v2` (`contents: write`, `generate_release_notes`) chỉ khi `ref_type == tag`. Version vẫn lấy từ `pubspec.yaml` (`+N` user tăng trước khi tag); tag chỉ là nhãn tên file/Release.
- Lý do: người dùng cài APK từ GitHub Releases không cần Play; AAB kèm sẵn để upload Play; keystore không vào repo; tái dùng fallback ký debug nên workflow không vỡ khi chưa có secret.
- Hệ quả: hướng dẫn D.8 trong setup-google.md; user cần tạo 4 secret keystore. Chưa tự bump version từ tag (tránh lệch pubspec ↔ Play versionCode).

## 2026-09-22 — D039 — Redesign Phase 0: nền theme pastel (KadeColorSet/KadePalette, KadeColors extension, buildKadeTheme, font bundle tĩnh, ThemeIdNotifier/DarkModeNotifier)
- Bởi: agent (theo REDESIGN_PLAN.md §2, kế hoạch do user cung cấp và đã chốt)
- Quyết định: (1) `lib/core/theme/kade_palette.dart`: `KadeColorSet` (18 field đúng tên `themes.js`: bg/sf/sf2/tx/mu/ac/acT/ac1/ac2/on/b/bT/b1/off/offT/sun/line/sh) + `KadePalette` (id/name/light/dark); `kadePalettes` port 1-1 6 bộ màu × sáng/tối từ `plan/new-ui/Kade Android app design/themes.js` (không tự thêm màu); `kadePaletteById` tra theo id (không thấy → `hong`). (2) `lib/core/theme/kade_theme_extension.dart`: `KadeColors extends ThemeExtension<KadeColors>` bọc đúng 18 field trên (`copyWith`/`lerp` chuẩn) — mọi widget lấy qua `Theme.of(context).extension<KadeColors>()!`. (3) `lib/core/theme/kade_theme.dart`: `buildKadeTheme(palette, {required dark})` — `ThemeData(colorSchemeSeed: set.ac)` làm gốc rồi `copyWith` các field cụ thể (primary/secondary/surface/error... từ set.ac/set.b/set.bg/set.offT...) để widget Material chuẩn (Scaffold, AppBar...) không vỡ trước khi từng màn hình được restyle; `TextTheme` 2 font (Baloo 2 weight 600–800 cho display*/headline*, Be Vietnam Pro 400–600 cho phần còn lại — giữ size/letterSpacing mặc định Material 3, chỉ đổi family/weight/color); bo góc mặc định: Card 24px (`CardThemeData`), Dialog 24px, nút Filled/Elevated/Outlined/Text dạng pill 999px (`StadiumBorder`), Chip pill nền `sf2`; gắn extension `KadeColors.fromSet(set)`. CHƯA đụng `NavigationBarThemeData`/`NavigationRailThemeData` (để Phase 2 theo đúng REDESIGN_PLAN.md §4). (4) Font: bundle tĩnh vào `assets/fonts/` (không dùng `google_fonts` runtime — app dùng offline nhiều, tránh phụ thuộc mạng lần đầu mở app + tránh FOUT, đúng quyết định đã chốt ở §2.2). Baloo 2 trên Google Fonts (repo `google/fonts`) chỉ phân phối dưới dạng 1 file variable font duy nhất (`Baloo2[wght].ttf`) — đổi tên thành `Baloo2-Variable.ttf` khi bundle (tránh dấu `[]` trong tên file, an toàn hơn trên Windows/Gradle) và khai 3 entry weight 600/700/800 cùng trỏ file này trong `pubspec.yaml` — Flutter hỗ trợ variable font qua nhiều entry weight trỏ 1 file. Be Vietnam Pro có bản static riêng từng weight trong cùng repo → lấy đúng 4 file Regular/Medium/SemiBold/Bold (400/500/600/700) đúng theo plan §2.2, không cần variable font. (5) `lib/data/settings_provider.dart` thêm `ThemeIdNotifier` (key `themeId`, mặc định `'hong'`, method `set`) và `DarkModeNotifier` (key `darkMode`, state `bool?`, `null` = theo hệ thống — `set(null)` xóa key khỏi box thay vì ghi giá trị null) theo đúng pattern `HolidayRemindDaysNotifier` đang có, không đổi notifier cũ nào. (6) `lib/main.dart`: `KadeApp` đổi từ `StatelessWidget` sang `ConsumerWidget`; `MaterialApp.router` dùng `theme`/`darkTheme`/`themeMode` dựng từ `buildKadeTheme(palette, dark: …)` + `ref.watch(themeIdProvider)`/`ref.watch(darkModeProvider)`, không đụng gì trong `AppLifecycle`/logic điều hướng (đúng thay đổi tối thiểu plan §2.3 yêu cầu).
- Lý do: bảng màu thiết kế (18 field) không map 1-1 vào field chuẩn của Material 3 `ColorScheme` (ví dụ `sun`, `off`, `sh` không có chỗ tương ứng) nên cần `ThemeExtension` riêng; vẫn giữ `colorSchemeSeed` + `copyWith` một phần `ColorScheme` để các widget Material mặc định (chưa được restyle ở phase sau) không vỡ giao diện ngay từ Phase 0. Đặt bo góc/pill ở cấp `ThemeData` (không sửa từng widget trong `features/**`) để mọi `Card`/`ElevatedButton` hiện có tự đổi giao diện mà không cần đụng file nào ngoài phạm vi Phase 0 — đúng tiêu chí "Kiểm tra sau Phase 0" (REDESIGN_PLAN.md §2.4): UI từng màn hình vẫn y nguyên bố cục, chỉ đổi màu/font/bo góc nền tảng.
- Hệ quả: `lib/core/event_style.dart` (`kindColor`, `userEventColors`, `layerColor`, `EventTag`, `UserEventTag`, `TypeTag`) CHƯA đổi giá trị màu theo bảng `KIND`/`USER` của `themes.js` — việc đó thuộc Phase 1 (đụng lưới tháng dùng các hàm này), làm đúng lúc, không làm trước theo AGENTS.md §3. `NavigationBarThemeData`/`NavigationRailThemeData` sẽ thêm vào `buildKadeTheme` ở Phase 2 (REDESIGN_PLAN.md §4). Màn "Giao diện" (chọn palette + Sáng/Tối, gọi `ThemeIdNotifier.set`/`DarkModeNotifier.set`) chưa có UI — thuộc Phase 6; 2 notifier đã sẵn để phase đó dùng ngay, không cần đổi lại. Agent KHÔNG có Flutter SDK trong môi trường tạo các file này nên chưa tự chạy `flutter analyze`/`flutter test`/`flutter build web`/`apk --debug` — khác với quy trình D031 (agent tự verify rồi mới báo); chờ user chạy 4 lệnh này trên máy thật và báo kết quả (mục "Cần user làm" trong PROGRESS.md) trước khi agent nhận là Phase 0 xong và sang Phase 2.

## 2026-09-22 — D040 — CI build web + Android trên mọi branch push
- Bởi: agent theo yêu cầu user
- Quyết định: mở rộng `.github/workflows/deploy-web.yml` thành workflow `build-and-deploy`, chạy test + web release + Android debug APK cho mọi branch push; chỉ `main` chạy deploy Pages. Android debug được upload thành artifact; workflow tag `v*` vẫn dành riêng cho release APK/AAB ký.
- Lý do: mọi push đều phát hiện lỗi compile Android sớm mà không cần keystore; tránh chạy trùng workflow release khi push tag.
- Hệ quả: build CI cần Java 17; các push branch không phải `main` không deploy Pages.

## 2026-09-23 — D041 — Giữ layout redesign không overflow trong widget test
- Bởi: agent
- Quyết định: cấp header MonthView 140px cho header hai hàng; cho nội dung DayTile render tự nhiên trong OverflowBox và cắt bằng ClipRect theo chiều cao ô; gộp nhãn âm lịch + can chi năm thành một dòng trong DayDetail và dùng tên tháng dài để tránh trùng tiêu đề tháng phía sau dialog.
- Lý do: redesign làm header/ô lịch vượt constraint và 27 test UI fail; cách này giữ đủ nội dung, chỉ cắt tag ở ô quá thấp, đồng thời không đổi route hay logic dữ liệu.
- Hệ quả: header tháng cao hơn; ô lịch rất thấp ưu tiên ngày + âm lịch, tag phụ có thể bị cắt; toàn bộ 135 test và analyze pass.

## 2026-09-25 — D042 — Redesign Phase 5 giữ control Flutter và đổi shape/style
- Bởi: agent
- Quyết định: màn Đổi ngày giữ `TextField`, `Checkbox` và `FilledButton` với style pill/bo góc theo `KadeColors`; phần kết quả dùng `Text.rich` để số và ngày nổi bật bằng Baloo 2. Giữ nguyên state, cách gọi engine và validation.
- Lý do: control chuẩn có sẵn nhập bàn phím, focus và semantics; style đủ bám thiết kế mà không cần viết control mới.
- Hệ quả: test converter dùng `buildKadeTheme` như app thật; nội dung và ý nghĩa các assert không đổi.

## 2026-09-25 — D043 — Màn Giao diện mở bằng Navigator cục bộ
- Bởi: agent
- Quyết định: Settings mở `ThemeScreen` bằng `Navigator.push(MaterialPageRoute)`; màn chọn 6 palette từ `kadePalettes`, Sáng/Tối qua `DarkModeNotifier`, thêm nút "Theo hệ thống" để trả về mặc định `null`.
- Lý do: REDESIGN_PLAN.md vừa yêu cầu màn mới vừa giữ `core/router.dart` nguyên 100%; route cục bộ đáp ứng cả hai. Nút reset giúp người dùng quay lại chế độ theo hệ thống đã có trong provider.
- Hệ quả: không thêm route/deep link cho màn Giao diện; test kiểm chọn màu, chế độ và Hive settings.

## 2026-09-25 — D044 — Redesign widget Android theo mẫu 4c
- Bởi: user ("phase 7 4c, còn lại tùy ý")
- Quyết định: widget 2×2 dùng nền accent Hồng phấn, đĩa tròn sáng chứa ngày dương và khối chữ âm lịch bên phải; widget 4×2 giữ nửa trái cùng bố cục, nửa phải sáng hiển thị 3 sự kiện sắp tới với nhãn ÂL/DL, ngày và tên. Giữ dữ liệu `days_json` và lịch cập nhật hiện tại; dùng drawable màu/bo góc native, bỏ gradient/bóng CSS và rút 5 dòng mẫu còn 3 để đọc được ở chiều cao 2 ô.
- Lý do: Android RemoteViews và kích thước 4×2 không đủ chỗ cho 5 hàng hai dòng như CSS mẫu; user cho phép chọn cách đơn giản hóa. Màu widget lấy palette Hồng phấn mặc định, bản tối theo `values-night`; không nối theme picker Flutter sang widget trong phase này để không đổi logic/data sync.
- Hệ quả: sửa Kotlin/XML/res colors và copy font vào Android `res/font`; không đổi schema Hive hay `packages/*`. Test tay widget trên launcher theo `docs/manual-test.md`.

## 2026-09-25 — D045 — Widget theo bộ màu và Sáng/Tối trong app (sửa D044)
- Bởi: user ("màu chính có thể linh hoạt theo user chọn trong app không?")
- Quyết định: widget 4c dùng đúng màu palette và chế độ Sáng/Tối đã chọn trong app. `WidgetUpdater` đẩy cả bảng màu sáng/tối cùng `days_json` và cập nhật ngay khi `themeId` hoặc `darkMode` đổi; Kotlin chọn màu tương ứng, với "Theo hệ thống" lấy chế độ từ Android khi widget vẽ lại.
- Lý do: widget là phần mở rộng của giao diện app; giữ cố định Hồng phấn như D044 không phản ánh lựa chọn của người dùng. Dùng chung token `KadePalette` từ Dart tránh hai bảng màu bị lệch.
- Hệ quả: bổ sung trường `theme` vào payload widget (không đổi Hive/schema sync), tô drawable qua ImageView/RemoteViews; tag ÂL/DL dùng nền trung tính để hợp mọi palette. Thay phần D044 nói widget luôn lấy Hồng phấn mặc định.

## 2026-09-28 — D046 — Hiệu ứng UI từ Snipz và hai mức đồ họa
- Bởi: user yêu cầu; agent chọn cách tích hợp
- Quyết định: port `Snap Rail`, `Notification Slide-in`, `Undo snackbar` và `Particle Field` từ Snipz vào Kade. Bottom nav compact dùng chuyển động Snap Rail; notification dùng một host chung với dot success/info/warning/error; xóa sự kiện giữ dialog xác nhận rồi cho hoàn tác thật; cài đặt `GraphicsMode` gồm `normal`/`fancy`, mặc định `normal`, lưu key `graphicsMode` trong box settings. `fancy` bật Particle Field mật độ 1.6 (tối đa 140 hạt) với màu `ac`/`b`/`sun` của palette và dùng `liquid_glass_widgets` đúng một surface ở bottom nav.
- Lý do: host chung giữ feedback sống qua đổi route; mặc định Bình thường bảo toàn pin/hiệu năng; particle lấy token theme để không lệch 6 palette; `GlassContainer` riêng ở nav đáp ứng giới hạn chỉ dùng package một chỗ.
- Hệ quả: không đổi schema Hive/UserEvent/SyncEnvelope; thêm dependency `liquid_glass_widgets ^1.7.2`; `UserEventsNotifier.restore` bỏ tombstone với `updatedAt` mới để sync được thao tác hoàn tác. Các vị trí liquid glass khác chỉ đề xuất, không sửa.

## 2026-09-28 — D047 — Phát hành v1.0.2+8
- Bởi: user yêu cầu tăng version, push và tạo tag
- Quyết định: tăng app từ `1.0.1+7` lên `1.0.2+8`, commit trên `main`, push `main` rồi tạo/push tag `v1.0.2+8`.
- Lý do: đây là bản patch UI kế tiếp và Android `versionCode` phải tăng từ 7 lên 8; format tag giữ đúng chuỗi các tag release hiện có.
- Hệ quả: push `main` kích hoạt workflow build/deploy web + APK debug; tag `v*` kích hoạt workflow release APK + AAB.

## 2026-09-28 — D048 — Bottom nav Xịn xò dùng GlassTabBar nổi (sửa D046)
- Bởi: user chốt lại mục tiêu; agent đối chiếu API `liquid_glass_widgets` 1.7.2
- Quyết định: đồ họa `normal` giữ `SnapRailNavigationBar`; đồ họa `fancy` thay hẳn thanh này bằng `GlassTabBar.bottom` trong `GlassScaffold` nền trong suốt, `extendBody` mặc định bật để nội dung/particle nằm phía sau bar. Màu kính, indicator, icon và glow lấy từ `KadeColors` của palette đang chọn.
- Lý do: user xác nhận Xịn xò phải dùng chính bottom navigation của package, không phải bọc/cải tiến Snap Rail hiện tại; `GlassScaffold` là pattern chính thức của package cho z-order, safe area và bar floating.
- Hệ quả: bỏ `liquidGlass` và `GlassContainer` khỏi Snap Rail; `liquid_glass_widgets` vẫn chỉ xuất hiện ở duy nhất bottom nav compact của chế độ Xịn xò. Phần D046 nói `GlassContainer` là surface của Snap Rail không còn áp dụng.

## 2026-09-28 — D049 — Phát hành v1.0.3+9
- Bởi: user yêu cầu tăng version, push và tạo tag mới
- Quyết định: tăng app từ `1.0.2+8` lên `1.0.3+9`, push `main` rồi tạo/push tag `v1.0.3+9`.
- Lý do: đây là bản patch sửa bottom nav Xịn xò; Android `versionCode` tăng tuần tự từ 8 lên 9.
- Hệ quả: push `main` kích hoạt build/deploy Web và APK debug; tag `v1.0.3+9` kích hoạt release APK + AAB.

## 2026-09-28 — D050 — Bottom nav dùng liquid glass premium và nền nổi
- Bởi: user yêu cầu; agent chọn cấu hình theo `liquid_glass_widgets 1.7.2`
- Quyết định: chế độ Xịn xò đặt `GlassTabBar.bottom` và nền kính ở `GlassQuality.premium`, tăng khúc xạ và giảm mờ sương, đồng thời đặt rõ style nhãn không trang trí. Chế độ Bình thường bật `Scaffold.extendBody` để danh sách chạy dưới pill Snap Rail nổi.
- Lý do: cấu hình `standard` trước đó chỉ cho bề mặt mờ; Scaffold Bình thường dành riêng vùng cuối màn hình cho nav.
- Hệ quả: nav Xịn xò dùng mức render GPU cao nhất tại một surface tĩnh; nav Bình thường cho nội dung phía sau tiếp tục cuộn và hiện quanh pill. Không đổi schema hoặc logic dữ liệu.

## 2026-09-28 — D051 — Phát hành v1.0.4+10
- Bởi: user yêu cầu sau khi hoàn thành sửa UI thì tăng version, push và tạo tag để build web + APK
- Quyết định: tăng app từ `1.0.3+9` lên `1.0.4+10`, commit trên `main`, push `main`, tạo và push tag `v1.0.4+10`.
- Lý do: đây là patch sửa bottom nav; Android `versionCode` tăng tuần tự từ 9 lên 10.
- Hệ quả: push `main` kích hoạt workflow deploy web; tag `v1.0.4+10` kích hoạt workflow release Android APK + AAB.

## 2026-09-28 — D052 — Chừa vùng an toàn dưới floating nav
- Bởi: user báo nội dung màn hình bị floating nav che và yêu cầu luôn có khoảng trống lớn hơn nav ở cuối nội dung.
- Quyết định: ở layout compact, AppShell dành 96 logical pixels cộng safe area dưới cho mọi tab, áp dụng cho cả Snap Rail và GlassTabBar. Danh sách dài vẫn cuộn trong phần nội dung đã thu hẹp; lịch tháng và nội dung không cuộn kết thúc phía trên nav.
- Lý do: khoảng trống chung xử lý đồng thời các trang có list cuộn và bố cục co giãn không có scroll, không phải lặp padding theo từng màn.
- Hệ quả: cập nhật kỳ vọng R.8; nội dung tab không còn chạy sau pill, thay cho phần tương ứng trong D050. Không đổi schema hay dữ liệu.

## 2026-09-28 — D053 — Giữ nội dung chạy dưới nav và thêm scroll tail (sửa D052)
- Bởi: user làm rõ nav phải tiếp tục nhìn xuyên nội dung như cũ; khoảng trống chỉ nằm sau nội dung trong vùng cuộn.
- Quyết định: giữ `extendBody` và overlay hiện tại. Scroll view của các tab compact nhận trailing padding 96 logical pixels cộng safe area; lịch tháng giữ kích thước ban đầu và có thể cuộn dọc qua khoảng đệm cuối để đưa hàng cuối lên trên nav.
- Lý do: cách này giữ hiệu ứng floating/liquid glass và cho phép cuộn tới phần nội dung trước đó bị nav che.
- Hệ quả: thay cách bố trí D052; R.8 kiểm tra nội dung vẫn thấy xuyên dưới bar và cuối list cuộn lên trên bar. Không đổi schema hay dữ liệu.

## 2026-09-28 — D054 — Lịch tháng vừa khít phía trên nav, không cần cuộn
- Bởi: user muốn xem đủ tháng ngay mà không phải cuộn; khoảng trống cuối vẫn dành cho vùng nav.
- Quyết định: riêng Lịch tháng giữ lưới co giãn theo chiều cao còn lại và đặt spacer cuối 96 logical pixels cộng safe area bên dưới; không bọc toàn màn trong scroll view. Các tab dạng danh sách vẫn dùng trailing scroll padding như D053.
- Lý do: lịch tháng là lưới hữu hạn cần xem trọn ngay; giữ lưới phía trên spacer để hàng cuối không nằm dưới nav.
- Hệ quả: sửa phần Lịch tháng trong D053; nav tiếp tục nổi/nhìn xuyên, lưới có thể thấp hơn trên màn hình ngắn. Không đổi schema hay dữ liệu.

## 2026-09-28 — D053 — Giữ layout Giao diện ổn định và dùng Tab Pill Glide
- Bởi: user yêu cầu Settings không nhảy khi đổi đồ họa, thêm “Theo hệ thống” cùng nhóm chế độ, và dùng animation Tab Pill Glide từ Snipz cho các dải lựa chọn tương tự.
- Quyết định: compact AppShell luôn dùng cùng `GlassScaffold`; chỉ thay bottom bar Snap Rail/GlassTabBar theo đồ họa. Dùng Tab Pill Glide cho Chế độ, Đồ họa, Âm/Dương lịch và quy tắc tháng nhuận; Chế độ có ba lựa chọn Sáng/Tối/Theo hệ thống.
- Lý do: giữ Navigator/layout của tab ổn định khi đổi graphics mode và có một animation nhất quán cho nhóm lựa chọn dạng pill.
- Hệ quả: giữ nguyên `darkMode` bool/null và `graphicsMode`; không migration/schema Hive. Cập nhật plan và checklist R.6/R.8.

## 2026-09-28 — D054 — Phát hành v1.0.5+11
- Bởi: user yêu cầu sau khi hoàn tất sửa UI thì tăng version, push và tạo tag để phát hành web/APK.
- Quyết định: tăng app từ `1.0.4+10` lên `1.0.5+11`, push `main`, tạo và push tag `v1.0.5+11`.
- Lý do: bản này sửa ổn định layout Giao diện và bổ sung chuyển động cho các pill; Android `versionCode` tăng từ 10 lên 11.
- Hệ quả: push `main` kích hoạt deploy Web; tag `v1.0.5+11` kích hoạt workflow release APK + AAB.

## 2026-09-28 — D055 — Giữ nav xuyên nội dung, thêm khoảng cuối vùng cuộn
- Bởi: user làm rõ yêu cầu scroll tail và muốn Lịch tháng không cần cuộn.
- Quyết định: giữ `extendBody`/nav overlay; các ListView compact thêm 96 logical pixels cộng safe area ở cuối. Riêng Lịch tháng dành spacer cùng chiều cao dưới lưới co giãn để mọi hàng hiện ngay mà không cuộn.
- Lý do: danh sách dài vẫn đưa mục cuối lên khỏi nav; lịch tháng hữu hạn xem trọn ngay, trong khi nav giữ kiểu nổi trong suốt.
- Hệ quả: thay phần layout-reservation/scroll-month của D052/D053; R.8 kiểm tra cả hai hành vi. Không đổi schema hay dữ liệu.

## 2026-09-28 — D056 — Phát hành v1.0.6+12
- Bởi: user yêu cầu tăng version, push và tạo tag mới để release Web/APK.
- Quyết định: tăng app từ `1.0.5+11` lên `1.0.6+12`, commit trên `main`, push `main` và tag `v1.0.6+12`.
- Lý do: đưa cách xử lý scroll tail và khoảng cuối Lịch tháng đã chốt vào bản kế tiếp; Android `versionCode` tăng tuần tự từ 11 lên 12.
- Hệ quả: push `main` kích hoạt deploy Web; tag `v1.0.6+12` kích hoạt release APK + AAB.

## 2026-12-09 — D057 — Nhóm Cài đặt, chuyển trang và dock Hôm nay trên Android
- Bởi: user chốt hành vi trong chat, agent chọn cách tích hợp
- Quyết định: Android chuyển Nhắc nhở vào đầu Sự kiện của tôi và gom Đồng bộ Google/Sao lưu trong Dữ liệu và đồng bộ. Dùng Depth cho trang push, chuyển tab từ mũi tên thẻ bằng slide. Hai kiểu dock Đầy đủ/Tinh gọn tự mở thẻ khi có mục hôm nay, lọc theo lớp đang bật và tính cả sự kiện cá nhân. Ghép Bộ màu/Xem trước, lấy chuyển động vòng lan và icon của Snipz Theme Switch khi đổi độ sáng thực tế, bỏ giọt rơi.
- Lý do: giữ điều hướng và nội dung lịch dễ nhìn, tận dụng dữ liệu và các thao tác hiện có. Chụp một khung theme cũ để hé lộ theme mới mà vẫn giữ cùng cây route và trạng thái cuộn.
- Hệ quả: thêm `dockStyle` trong box settings, mặc định Đầy đủ. Web giữ điều hướng/bố cục cũ. Không đổi schema sự kiện, không đổi luồng Google hay nhắc nhở.

## 2026-12-09 — D058 — Lưới lịch bám theo thao tác kéo và số tháng cuộn 3D
- Bởi: user chốt hành vi cho Android và Web, agent chọn cách tích hợp
- Quyết định: khóa theo trục chính mỗi lượt kéo. Kéo trái/lên sang tháng sau, phải/xuống về tháng trước. Chốt theo quãng kéo hoặc vận tốc, kéo ngắn thì trả lưới về. Nút ◀ ▶ dùng lượt trượt ngang cùng hiệu ứng số tháng.
- Lý do: coi cả lưới là một khối và chỉ dựng thêm lưới tháng kề khi cần. Khi chốt, cuộn hai mặt số cũ/mới trong một dòng theo Drum Clock và đổi năm cùng mặt số khi qua năm mới.
- Hệ quả: URL vẫn là trạng thái tháng được chốt sau chuyển động. Dùng lại quy tắc duyệt tháng âm, giữ hàng ngày trong tuần và phần còn lại của trang ở ngoài vùng trượt. Với giảm chuyển động, chốt trực tiếp khi nhả tay hoặc bấm nút.

## 2026-12-09 — D059 — Push main tự tạo Android Release
- Bởi: user yêu cầu tự phát hành khi push main, agent chọn cách tính phiên bản và phát hành
- Quyết định: `release-android` xếp các lượt phát hành cùng hàng đợi. Dùng `pubspec.yaml` và tag hiện có để tính phiên bản; Flutter nhận `--build-name` và `--build-number`. Tạo tag tại commit đã build sau khi có APK/AAB.
- Lý do: release dùng đúng phiên bản nhúng trong app, mỗi lượt có tag riêng và chạy lại cùng commit dùng lại tag đó.
- Hệ quả: cập nhật D038. Push tag thủ công giữ luồng phát hành, chạy tay trên nhánh tạo artifact, giữ cách ký hiện tại. Workflow không tự sửa `pubspec.yaml` hoặc tạo commit trên `main`.

## 2026-12-10 — D060 — Căn widget theo mẫu 4c và sửa chữ thông báo
- Bởi: user chốt mẫu, theo màu app và tối đa 3 sự kiện khi đủ chỗ. Agent chọn cách tích hợp.
- Quyết định: đĩa ngày dương lấn ra góc, widget 4×2 chia cột 44/56 và xếp các hàng sự kiện từ trên. Android 12 trở lên chọn 1–3 hàng bằng layout RemoteViews theo chiều cao. Android cũ dùng chiều cao tối thiểu launcher báo và cập nhật khi resize. Host thông báo lấy kiểu chữ từ theme.
- Lý do: giữ các tỷ lệ và khoảng cách chính của mẫu, đồng thời dành chỗ cho hai dòng của mỗi sự kiện theo cỡ chữ hệ thống. Một kiểu chữ ở host bao phủ cả thanh Hoàn tác và thông báo trượt.
- Hệ quả: giữ dữ liệu ngày, quy tắc lọc, nội dung can chi / sự kiện hôm nay và palette Sáng/Tối hiện có. Bổ sung kiểm tra hồi quy chữ thông báo và ca test tay resize widget.

## 2026-12-10 — D061 — Tương tác thẻ Hôm nay trên dock Android
- Bởi: user chốt hành vi và màu avatar, agent chọn cách tích hợp.
- Quyết định: cả hai kiểu dock lấy màu gốc theo loại lễ hoặc màu đã chọn cho sự kiện cá nhân hằng năm/một lần. Nút thu/mở nằm ở giữa phía trên dock và lưu trạng thái trong phiên. Bỏ highlight khi nhấn và ripple trên nội dung thẻ. Riêng Tinh gọn co/nảy khi nhấn, vuốt vòng các mục và trượt ngang khi đổi tab.
- Lý do: kéo lên ở Tinh gọn cho xem trước cùng trang Chi tiết. Khi mở từ dock ở cả hai kiểu, kéo xuống từ tiêu đề hoặc quá đầu danh sách để quay về dock, giữ thao tác cuộn và đổi ngày trong Chi tiết.
- Hệ quả: router giữ nguồn mở từ dock khi đổi ngày trong Chi tiết. Trạng thái thu thẻ sống trong ProviderScope, không ghi Hive. Điều hướng Web giữ luồng hiện có.


## 2026-12-31 — D062 — Giới hạn nhãn ô lịch theo số hàng tháng và tùy chọn 3–5 sự kiện ở widget 4×2
- Bởi: user chốt hành vi trong chat; agent chọn cách tích hợp.
- Quyết định: (1) Ô lịch tháng (`DayTile`) giới hạn số nhãn sự kiện theo số hàng của tháng: 4 hàng tối đa 3 nhãn, 5 hàng tối đa 2, 6 hàng tối đa 1; khi ngày có nhiều hơn mức này, hiện thêm ô `+N` (`MoreEventsTag`) cho số sự kiện còn lại. (2) Thêm cài đặt Android `widgetUpcomingCount` trong box settings (3/4/5, mặc định 4) đặt trong Giao diện bằng `TabPillGlide`. `WidgetUpdater` đẩy thêm `upcomingLimit` và `WidgetData.upcoming` (quét 95 ngày qua `visibleDayItems`, gộp sự kiện nhiều ngày về ngày bắt đầu) để widget 4×2 hiển thị đủ 3–5 sự kiện ngay cả ở các tháng thưa lễ; `KadeWidgetProvider` có đủ 5 hàng (`up_row1..up_row5`) và điều chỉnh khoảng cách/cỡ chữ theo mức 3/4/5 (vẫn hạ số hàng khi bị thu thấp hoặc cỡ chữ hệ thống lớn).
- Lý do: số hàng 4/5/6 đổi chiều cao ô lịch đáng kể nên giới hạn cố định 3 nhãn không hợp mọi tháng và không báo còn sự kiện ẩn; widget 4×2 còn nhiều khoảng trống dưới 3 dòng và 35 ngày đôi khi chỉ có 3 lễ.
- Hệ quả: không đổi schema Hive (`UserEvent`/`SyncEnvelope`), giữ `widgetDays = 35` và fallback đọc `days` nếu JSON cũ thiếu `upcoming`. Cập nhật `docs/manual-test.md` R.12.

## 2026-12-31 — D063 — Nền tảng chung tích hợp Google Calendar (Plan 0 Setup S1–S6) và màn Tiện ích Android
- Bởi: user chốt đặc tả trong `plan/gg-calendar-integrated/00-plan-setup.md`; agent chọn chi tiết kiến trúc.
- Quyết định: (1) Bổ sung `url_launcher: ^6.3.1` + `<queries>` `https`, cờ `Env.enableGoogleCalendar` (`KADE_ENABLE_GCAL`, mặc định `false`) bọc bởi `enableGoogleCalendarProvider` để test/UI bật tắt độc lập. (2) Tách `BearerClient` dùng chung cho Drive và Calendar; mở rộng `GoogleAuth.accessToken({scopes, interactive})` + `AuthState.calendarGranted` + `AuthNotifier.calendarToken()` + `clearToken(forCalendar:)`. (3) Lưu cache Google Calendar trong box riêng `google_calendar_cache` (`Box<String>`, JSON freezed `GoogleCalendarMeta` / `GoogleCalendarEvent`, offline-first, không đổi schema `UserEvent`/`SyncEnvelope`), tự bỏ tick `#holiday` và `#contacts` khi kết nối lần đầu, giữ cache cũ và bật `sessionExpired` khi 401. (4) Thêm `EventLayer.googleCalendar` và 3 nhóm ưu tiên lớn `EventPriorityGroup {app, personal, google}` với `eventPriorityOrderProvider` (auto-save vào `settings`), `effectiveEventPriorityOrderProvider` (Web cố định `app → personal → google`, Android dùng thứ tự kéo thả) và `showGoogleBadgeProvider` (mặc định `true`). `WidgetUpdater` nghe trực tiếp các Notifier nguồn (E019) và debounce 400ms khi kéo thả thứ tự; `WidgetData` đẩy `showGoogleBadge` sang `KadeWidgetProvider.kt` (`up_gg_tag1..5` + `ColorUtils.calculateLuminance`). (5) Chuyển chọn 3/4/5 sự kiện widget 4×2 từ `ThemeScreen` sang màn Cài đặt Android-only **Tiện ích** (`/settings/widget`) gồm 3 block (Visualize `4×2`/`2×2` mặc định `4×2` theo quy tắc S-T3, Số lượng `3/4/5`, Kéo thả 3 nhóm Auto-save dùng `ReorderableListView.onReorderItem` + đồng bộ `DayDetailScreen`). Radio `[GG]` dùng `RadioGroup<bool>` đặt trong card Google Calendar.
- Lý do: tách hoàn toàn nền tảng dùng chung 🟢 khỏi luồng OAuth Testing 🟡 / Production 🔵 / 2 chiều 🟣, giữ nguyên 100% logic Drive sync và toàn bộ test cũ thông qua `FakeGoogleCalendarStore` + `memoryGoogleCalendarBox()` trong `test_app.dart`.
- Hệ quả: không đụng `packages/lunar_core`, `packages/calendar_data` hay schema `UserEvent`/`SyncEnvelope`. `ThemeScreen` không còn `widget-upcoming-count-control` (cập nhật `android_interface_test.dart`). Cập nhật `docs/manual-test.md` R.13.
