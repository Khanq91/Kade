/// Text UI tiếng Việt có dấu, gom 1 chỗ (chưa i18n) — AGENTS.md §7.
abstract final class Strings {
  static const appName = 'Kade';

  // Bottom nav
  static const navCalendar = 'Lịch';
  static const navUpcoming = 'Sắp tới';
  static const navConvert = 'Đổi ngày';
  static const navSettings = 'Cài đặt';

  // Sắp tới
  static const upcomingTitle = 'Sắp tới';
  static const tomorrow = 'Ngày mai';
  static const noUpcoming = 'Không có sự kiện trong 60 ngày tới';
  static const layerPersonal = 'Cá nhân';
  static const layersLabel = 'Lớp hiển thị';

  /// "Còn 5 ngày".
  static String inDays(int n) => 'Còn $n ngày';

  /// "TH 1".."TH 12" (badge ngày trong "Sắp tới", `.dc.html` §isUpcoming
  /// `d.monthShort`).
  static String monthShort(int month) => 'TH $month';

  // Chung
  static const cancel = 'Hủy';
  static const back = 'Quay lại';
  static const close = 'Đóng';

  // Web (plan §4.4, bước 14)
  static const webStorageNotice =
      'Dữ liệu lưu trên trình duyệt này — bật đồng bộ Google trong Cài đặt để không mất khi xóa dữ liệu trình duyệt.';
  static const gotIt = 'Đã hiểu';
  static const enableSync = 'Bật đồng bộ';

  /// "Tháng 9 năm 2026" (hero card).
  static String monthYearLong(int month, int year) => 'Tháng $month năm $year';

  // Nhắc nhở (plan §3.8, §5.4, bước 16)
  static const remindSection = 'Nhắc nhở';
  static const remindHint =
      'Thông báo lúc 08:00 trên Android. Sự kiện cá nhân đặt "Nhắc trước" ngay trong form sự kiện.';
  static const remindHolidayLabel = 'Nhắc lễ trước';
  static const remindNone = 'Không nhắc';
  static const remindSameDay = 'Đúng ngày';
  static const remindField = 'Nhắc trước';
  static const remindWebHint = 'Chỉ nhắc trên Android (web không có thông báo)';
  static const notificationsDenied =
      'Chưa được phép hiện thông báo — bật cho Kade trong Cài đặt hệ thống → Thông báo';
  static const notificationChannel = 'Nhắc sự kiện';
  static const notificationChannelHint =
      'Nhắc trước ngày nghỉ lễ và sự kiện cá nhân';

  /// "3 ngày trước".
  static String remindDaysBefore(int n) => '$n ngày trước';
  static const lunarTag = 'ÂL';
  static const solarTag = 'DL';
  static const tagLegend = 'ÂL = âm lịch · DL = dương lịch · N = tháng nhuận';
  static const leap = 'nhuận';
  static const kindHoliday = 'Nghỉ lễ';
  static const kindMemorial = 'Kỷ niệm';
  static const kindInternational = 'Quốc tế';
  static const offDay = 'Ngày nghỉ';
  static const weekdaysShort = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const weekdays = [
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ nhật',
  ];
  static const lunarMonthNames = [
    'Giêng',
    'Hai',
    'Ba',
    'Tư',
    'Năm',
    'Sáu',
    'Bảy',
    'Tám',
    'Chín',
    'Mười',
    'Mười một',
    'Chạp',
  ];

  // MonthView
  static const today = 'Hôm nay';
  static const lunarMonthButton = 'Tháng âm';
  static const prevMonth = 'Tháng trước';
  static const nextMonth = 'Tháng sau';
  static const prevYear = 'Năm trước';
  static const nextYear = 'Năm sau';
  static const pickMonth = 'Chọn tháng dương';
  static const pickLunarMonth = 'Chọn tháng âm';
  static const noLeapMonthThisYear = 'Năm này không có tháng nhuận';

  /// "Tháng 2/2027".
  static const monthTitlePrefix = 'Tháng';
  static String monthTitle(int month, int year) =>
      '$monthTitlePrefix $month/$year';

  /// "Tháng Giêng Đinh Mùi" / "Tháng Sáu nhuận Ất Tỵ".
  static String lunarMonthTitle(int month, bool isLeap, String canChiYear) =>
      'Tháng ${lunarMonthNames[month - 1]}${isLeap ? ' $leap' : ''} $canChiYear';

  /// Nút tháng trong picker âm: "Giêng" / "Sáu nhuận".
  static String lunarMonthLabel(int month, bool isLeap) =>
      '${lunarMonthNames[month - 1]}${isLeap ? ' $leap' : ''}';

  // DayDetail
  static const lunarLabel = 'Âm lịch';
  static const yearLabel = 'Năm';
  static const canChiMonthLabel = 'Tháng';
  static const canChiDayLabel = 'Ngày';
  static const tietKhiLabel = 'Tiết khí';
  static const hoangDaoDay = 'Ngày hoàng đạo';
  static const hacDaoDay = 'Ngày hắc đạo';
  static const gioHoangDaoLabel = 'Giờ hoàng đạo';
  static const eventsTitle = 'Sự kiện';
  static const noEvents = 'Không có sự kiện';
  static const prevDay = 'Hôm trước';
  static const nextDay = 'Hôm sau';

  // Converter
  static const convertTitle = 'Đổi ngày';
  static const solarToLunarTitle = 'Dương → Âm';
  static const lunarToSolarTitle = 'Âm → Dương';
  static const pickSolarDate = 'Chọn ngày dương';
  static const dayField = 'Ngày';
  static const monthField = 'Tháng';
  static const yearField = 'Năm';
  static const leapCheckbox = 'Tháng nhuận';
  static const convertButton = 'Đổi';
  static const solarResult = 'Dương lịch';
  static const lunarResult = 'Âm lịch';
  static const invalidInput = 'Nhập ngày (1–30), tháng (1–12) và năm là số';

  /// "Năm 2027 không có tháng 5 nhuận".
  static String noLeapMonth(int month, int year) =>
      'Năm $year không có tháng $month nhuận';

  /// "Ngày 30/2/2027 âm lịch không tồn tại".
  static String lunarDateMissing(int day, int month, int year, bool isLeap) =>
      'Ngày $day/$month${isLeap ? ' $leap' : ''}/$year âm lịch không tồn tại';

  // Sự kiện cá nhân
  static const personalEvents = 'Sự kiện cá nhân';
  static const myEvents = 'Sự kiện của tôi';
  static const myEventsHint =
      'Ngày giỗ, sinh nhật, kỷ niệm… theo âm hoặc dương lịch';
  static const addEvent = 'Thêm sự kiện';
  static const newEvent = 'Sự kiện mới';
  static const editEvent = 'Sửa sự kiện';
  static const noUserEvents = 'Chưa có sự kiện nào';
  static const titleField = 'Tên sự kiện';
  static const titleRequired = 'Nhập tên sự kiện';
  static const solarType = 'Dương lịch';
  static const lunarType = 'Âm lịch';
  static const yearly = 'Lặp hàng năm';
  static const everyYear = 'hàng năm';
  static const durationField = 'Số ngày';
  static const leapRuleLabel = 'Năm có tháng nhuận trùng tháng';
  static const leapFirst = 'Tháng chính';
  static const leapSecond = 'Tháng nhuận';
  static const leapBoth = 'Cả hai';
  static const noteField = 'Ghi chú';
  static const colorLabel = 'Màu';
  static const save = 'Lưu';
  static const delete = 'Xóa';
  static const deleteEventTitle = 'Xóa sự kiện?';
  static const invalidEventDate = 'Ngày/tháng không hợp lệ';
  static const eventDateMissing = 'Ngày này không tồn tại trong năm đã chọn';

  /// '"Giỗ ông" sẽ bị xóa khỏi lịch.'
  static String deleteEventBody(String title) =>
      '"$title" sẽ bị xóa khỏi lịch.';

  /// "3 ngày".
  static String daysCount(int n) => '$n ngày';

  // Settings
  static const settingsTitle = 'Cài đặt';
  static const themeTitle = 'Giao diện';
  static const themePaletteLabel = 'Bộ màu';
  static const themeModeLabel = 'Chế độ';
  static const themeLight = 'Sáng';
  static const themeDark = 'Tối';
  static const themeSystem = 'Theo hệ thống';
  static const graphicsLabel = 'Đồ họa';
  static const graphicsNormal = 'Bình thường';
  static const graphicsFancy = 'Xịn xò';
  static const themePreview = 'Xem trước';
  static const navigationStyle = 'Kiểu thanh điều hướng';
  static const navigationFull = 'Đầy đủ';
  static const navigationCompact = 'Tinh gọn';
  static const widgetUpcomingLabel = 'Sự kiện tiếp theo ở widget 4×2';
  static String widgetUpcomingOption(int count) => '$count sự kiện';
  static const dataSyncTitle = 'Dữ liệu và đồng bộ';
  static const dataSyncHint = 'Đồng bộ Google và sao lưu sự kiện';
  static const openUpcoming = 'Mở Sắp tới';
  static String todayDockCount(int count) => '$count sự kiện hôm nay';
  static const todayDockHide = 'Ẩn thẻ Hôm nay';
  static const todayDockShow = 'Mở thẻ Hôm nay';
  static const remoteConfigSection = 'Lịch nghỉ bù theo năm';
  static const remoteConfigHint =
      'Ngày nghỉ thêm / làm bù do Nhà nước công bố từng năm, tải từ Google Sheet.';
  static const checkUpdates = 'Kiểm tra cập nhật';
  static const checking = 'Đang kiểm tra…';
  static const sourceLabel = 'Nguồn dữ liệu';
  static const sourceNone = 'Chưa có dữ liệu';
  static const sourceAsset = 'Mặc định kèm app';
  static const sourceCache = 'Đã lưu trên máy';
  static const sourceRemote = 'Vừa tải từ Google Sheet';
  static const versionLabel = 'Phiên bản';
  static const updatedAtLabel = 'Sheet sửa lúc';
  static const fetchedAtLabel = 'Kiểm tra lần cuối';
  static const never = 'Chưa bao giờ';
  static const unknown = 'Không rõ';
  static const noConfigUrl =
      'Chưa cấu hình KADE_CONFIG_URL trong dart_defines.json — chỉ dùng dữ liệu mặc định.';
  static const fetchUpdated = 'Đã cập nhật lịch nghỉ mới';
  static const fetchUpToDate = 'Lịch nghỉ đã là mới nhất';
  static const fetchSkipped = 'Mới kiểm tra gần đây, bỏ qua';
  static const fetchFailed = 'Không tải được, giữ dữ liệu đã có';
  static const offDays = 'Nghỉ';
  static const workDays = 'Làm bù';
  static const noOverrides = 'Không có ngày nghỉ bù nào';
  static const loadError = 'Không đọc được dữ liệu';

  /// "Năm 2027".
  static String yearTitle(int year) => 'Năm $year';

  // Đồng bộ Google (plan §5.1, §3.10)
  static const syncSection = 'Đồng bộ Google';
  static const syncHint =
      'Lưu sự kiện cá nhân vào thư mục riêng của app trên Google Drive và đồng bộ giữa các máy.';
  static const signInGoogle = 'Đồng bộ với Google';
  static const signingIn = 'Đang đăng nhập…';
  static const signOut = 'Đăng xuất';
  static const grantDrive = 'Cấp quyền Drive';
  static const driveGranted =
      'Đã cấp quyền Google Drive (thư mục riêng của app)';
  static const driveNotGranted = 'Chưa cấp quyền Google Drive';
  static const signInFailed = 'Đăng nhập không thành công';
  static const driveFailed = 'Không xin được quyền Drive';
  static const noWebClientId =
      'Chưa cấu hình KADE_WEB_CLIENT_ID trong dart_defines.json — tắt đồng bộ Google.';

  /// "Đăng nhập không thành công (clientConfigurationError: …)".
  static String signInError(String code, String? detail) =>
      '$signInFailed ($code${detail == null ? '' : ': $detail'})';

  /// "Không xin được quyền Drive (…)".
  static String driveAuthError(String code, String? detail) =>
      '$driveFailed ($code${detail == null ? '' : ': $detail'})';

  static const calendarAuthFailed = 'Không xin được quyền Google Calendar';

  /// "Không xin được quyền Google Calendar (…)".
  static String calendarAuthError(String code, String? detail) =>
      '$calendarAuthFailed ($code${detail == null ? '' : ': $detail'})';

  // Google Calendar (00-plan-setup.md)
  static const googleCalendarSection = 'Google Calendar';
  static const googleCalendarHint =
      'Hiển thị sự kiện từ Google Calendar song song với lịch âm dương Kade (chỉ đọc).';
  static const googleCalendarUntitled = '(Không tiêu đề)';
  static const googleCalendarTag = 'GG';
  static const googleCalendarConnect = 'Kết nối Google Calendar';
  static const googleCalendarRefresh = 'Làm mới lịch';
  static const googleCalendarRefreshing = 'Đang tải Google Calendar…';
  static const googleCalendarDisconnect = 'Ngắt kết nối';
  static const googleCalendarPickCalendars = 'Chọn lịch hiển thị';
  static const googleCalendarManagePermissions = 'Quản lý quyền Google';
  static const googleCalendarSignInFirst =
      'Hãy đăng nhập Google ở mục Đồng bộ Google trước khi kết nối lịch.';
  static const googleCalendarExpired = 'Phiên hết hạn · Làm mới';
  static const googleCalendarFailed = 'Không tải được Google Calendar';
  static const googleCalendarConnected = 'Đã kết nối Google Calendar';
  static const googleCalendarDisconnected = 'Đã ngắt kết nối Google Calendar';
  static const googleCalendarNoEvents = 'Không có sự kiện Google Calendar';
  static const googleCalendarOpenOriginal = 'Mở trên Google Calendar';
  static const googleCalendarHolidayWarning =
      'Có thể trùng ngày lễ Việt Nam có sẵn trong Kade';
  static const googleCalendarNoCalendars = 'Chưa có danh sách lịch';
  static const googleCalendarBadgeLabel = 'Nhãn [GG] cho sự kiện Google';
  static const googleCalendarShowBadge = 'Hiện nhãn [GG]';
  static const googleCalendarHideBadge = 'Ẩn nhãn [GG]';
  static const googleCalendarPromptConnectTitle = 'Kết nối Google Calendar?';
  static const googleCalendarPromptConnectBody =
      'Kết nối tài khoản Google trong Cài đặt để xem các sự kiện Google Calendar ngay trên Kade.';
  static const googleCalendarGoToSettings = 'Mở Cài đặt';
  static String googleCalendarFetchError(int? status, String detail) =>
      '$googleCalendarFailed (${status == null ? '' : 'HTTP $status: '}$detail)';
  static String googleCalendarLastSync(String when) => 'Cập nhật lúc: $when';
  static String googleCalendarSelectedCount(int selected, int total) =>
      'Đang bật $selected/$total lịch';

  // Màn Cài đặt Tiện ích (Android-only, T3 / S-T1..S-T4)
  static const widgetSettingsTitle = 'Tiện ích';
  static const widgetSettingsHint =
      'Xem trước widget, số sự kiện và thứ tự ưu tiên hiển thị';
  static const widgetPreviewTitle = 'Xem trước trực quan';
  static const widgetSize4x2 = 'Widget 4×2';
  static const widgetSize2x2 = 'Widget 2×2';
  static const widgetSampleBadge = 'Có dữ liệu minh họa';
  static const widgetUpdatedBadge = 'Đã cập nhật';
  static const widgetCountTitle = 'Số lượng sự kiện trên widget';
  static const widgetPriorityTitle = 'Thứ tự ưu tiên hiển thị';
  static const widgetPriorityHint =
      'Kéo thả để sắp xếp — tự động lưu và đồng bộ cho Widget, Chi tiết ngày và Lịch tháng.';
  static const priorityGroupApp = 'Sự kiện & Ngày lễ';
  static const priorityGroupAppHint = 'Nghỉ lễ, ngày kỷ niệm, ngày quốc tế';
  static const priorityGroupPersonal = 'Sự kiện cá nhân';
  static const priorityGroupPersonalHint = 'Sự kiện bạn tự tạo trong Kade';
  static const priorityGroupGoogle = 'Google Calendar';
  static const priorityGroupGoogleHint = 'Sự kiện cả ngày trước, rồi theo giờ';
  static const widgetSampleAppTitle = 'Ngày lễ mẫu (Tết Dương lịch)';
  static const widgetSamplePersonalTitle = 'Sự kiện cá nhân mẫu';
  static const widgetSampleGoogleTitle = 'Họp nhóm (Google Calendar)';

  // Sync Drive (plan §3.10)
  static const syncNow = 'Đồng bộ ngay';
  static const syncing = 'Đang đồng bộ…';
  static const neverSynced = 'Chưa đồng bộ lần nào';
  static const syncDone = 'Đã đồng bộ với Google Drive';
  static const syncNoAuth =
      'Chưa có quyền Drive — bấm Đồng bộ ngay và cấp quyền';
  static const syncBusy = 'Đang đồng bộ, chờ xong đã';
  static const syncFailed = 'Đồng bộ không thành công';
  static const syncSessionExpired = 'Phiên Google hết hạn — bấm Đồng bộ ngay';
  static const deleteRemote = 'Xóa dữ liệu trên Drive';
  static const deleteRemoteTitle = 'Xóa dữ liệu trên Drive?';
  static const deleteRemoteBody =
      'Xóa file đồng bộ trong thư mục riêng của app trên Google Drive rồi đăng xuất. Sự kiện trên máy này vẫn giữ nguyên.';
  static const deleteRemoteDone = 'Đã xóa dữ liệu trên Drive và đăng xuất';

  static String eventDeleted(String title) => 'Đã xóa “$title”';
  static const undo = 'Hoàn tác';

  /// "Đồng bộ lần cuối: 10/09/2026 16:40".
  static String lastSync(String when) => 'Đồng bộ lần cuối: $when';

  /// "Đã đồng bộ, nhận 3 thay đổi từ Drive".
  static String syncDoneChanged(int n) =>
      'Đã đồng bộ, nhận $n thay đổi từ Drive';

  /// "File trên Drive không đọc được (…) — không ghi đè".
  static String syncRemoteBad(String detail) =>
      'File trên Drive không đọc được ($detail) — không ghi đè';

  /// "Đồng bộ không thành công (Drive 401: Invalid Credentials)".
  static String syncDriveError(int? status, String detail) =>
      '$syncFailed (Drive${status == null ? '' : ' $status'}: $detail)';

  // Sao lưu (Export/Import JSON, plan §5.1)
  static const backupSection = 'Sao lưu';
  static const backupHint =
      'Xuất sự kiện cá nhân ra file JSON để giữ hoặc chuyển máy; nhập lại từ file đã xuất.';
  static const exportJson = 'Xuất file JSON';
  static const importJson = 'Nhập file JSON';
  static const importButton = 'Nhập';
  static const importConfirmBody = 'Sự kiện trùng id sẽ bị ghi đè.';
  static const backupInvalidJson = 'File không phải JSON hợp lệ';
  static const backupBadFile =
      'File không đúng định dạng Kade (thiếu danh sách sự kiện)';
  static const exportFailed = 'Không xuất được file';
  static const importFailed = 'Không đọc được file';

  /// "Đã xuất 3 sự kiện".
  static String exported(int n) => 'Đã xuất $n sự kiện';

  /// "Đã nhập 3 sự kiện".
  static String imported(int n) => 'Đã nhập $n sự kiện';

  /// "Nhập 3 sự kiện từ file?".
  static String importConfirmTitle(int n) => 'Nhập $n sự kiện từ file?';

  /// "File có phiên bản 2, app chỉ đọc được phiên bản 1".
  static String backupUnsupportedSchema(int found, int supported) =>
      'File có phiên bản $found, app chỉ đọc được phiên bản $supported';
}
