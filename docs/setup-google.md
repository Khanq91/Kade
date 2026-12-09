# Setup Google cho Kade

Hai phần độc lập. Phần A cần trước Phase 1 bước 5, phần B cần trước Phase 2 bước 10.
Tất cả là việc user làm tay trên console Google; agent chỉ cần kết quả (URL / Client ID).

---

## A. Google Sheet + Apps Script (remote config nghỉ bù)

### A.1 Tạo Sheet
1. Tạo Google Sheet mới, đặt tên `Kade Config`.
2. Đổi tên tab đầu thành `overrides` (đúng chữ thường).
3. Dòng 1 (header): `year` | `date` | `kind` | `note`
4. Nhập dữ liệu, ví dụ (số liệu minh họa — thay bằng thông báo chính thức của Bộ LĐTBXH):

| year | date | kind | note |
|---|---|---|---|
| 2027 | 2027-02-05 | off | Nghỉ Tết |
| 2027 | 2027-02-06 | off | Mùng 1 |
| 2027 | 2027-02-13 | work | Làm bù |

- `date`: gõ `YYYY-MM-DD` hoặc để Sheet tự nhận kiểu Date đều được.
- `kind`: `off` = nghỉ, `work` = làm bù. Dòng khác bị bỏ qua.
- Ngày lễ chính thức cố định (30/4, 2/9, Tết mùng 1–3…) **không** cần nhập — app đã có trong `calendar_data`. Chỉ nhập ngày nghỉ bù / hoán đổi thay đổi theo năm.

### A.2 Gắn Apps Script
1. Trong Sheet: menu **Extensions → Apps Script**.
2. Xóa nội dung mặc định, dán toàn bộ `tools/apps-script/Code.gs`.
3. Đặt tên project (góc trên trái): `Kade Config`. Ctrl+S.
4. Kiểm tra: chọn hàm `testConfig` ở dropdown (các hàm `buildJson_`, `toIsoDate_` không hiện vì tên kết thúc bằng `_` — Apps Script coi là private) → **Run**. Lần đầu sẽ hỏi quyền:
   *Review permissions → chọn tài khoản → Advanced → Go to Kade Config (unsafe) → Allow.*
   (Cảnh báo "unsafe" là vì script tự viết chưa verify — bình thường.)
5. Xem **Execution log** → phải thấy JSON có `years`.

### A.3 Deploy web app
1. **Deploy → New deployment**.
2. Bấm bánh răng cạnh "Select type" → **Web app**.
3. Điền:
   - Description: `v1`
   - Execute as: **Me**
   - Who has access: **Anyone**  ← quan trọng, nếu chọn "Anyone with Google account" app sẽ nhận HTML login thay vì JSON
4. **Deploy** → copy **Web app URL** (dạng `https://script.google.com/macros/s/AKfy.../exec`).
5. Mở URL đó trong tab ẩn danh → phải thấy JSON. Nếu thấy trang đăng nhập → quay lại bước 3.

### A.4 Đưa URL vào app
Không hardcode. Ở root repo, copy `dart_defines.example.json` → `dart_defines.json` (gitignored), dán URL vào `KADE_CONFIG_URL`.
Mọi lệnh run/build (từ `apps/kade`) thêm `--dart-define-from-file=../../dart_defines.json`. Agent đọc ở `lib/core/env.dart`.
Chưa có `apps/kade` (trước Phase 1) thì chỉ cần tạo file, chưa chạy gì.

### A.5 Cập nhật về sau
- **Sửa dữ liệu trong Sheet**: không cần deploy lại. Script có cache 5 phút → tối đa 5 phút sau app thấy.
- **Sửa code script**: **Deploy → Manage deployments → ✎ (Edit) → Version: New version → Deploy**. URL `/exec` giữ nguyên. Nếu bấm "New deployment" thay vì Edit thì URL đổi → phải đổi `KADE_CONFIG_URL`.
- `version` trong JSON = thời điểm Sheet được sửa lần cuối (tự động) → app chỉ cần so số lớn hơn.

### A.6 Lưu ý kỹ thuật (cho agent)
- URL `/exec` trả **302** sang `script.googleusercontent.com` rồi mới ra JSON. `package:http` và `fetch` trên web đều follow redirect — không cần xử lý gì.
- CORS: response JSON từ Apps Script web app "Anyone" cho phép GET từ browser. **Verify ngay ở Phase 1 bước 5** bằng cách chạy Flutter web và gọi thật. Nếu lỗi CORS → theo D008: đổi nguồn sang file JSON trên GitHub raw (Sheet vẫn là nơi soạn, chạy `test_` copy output ra file), ghi DECISIONS mới.
- Cold start Apps Script 1–3 giây. App đã có timeout 5s + cache + asset fallback nên không chặn UI.
- Không có auth, ai có URL cũng đọc được. Dữ liệu là ngày nghỉ công khai → chấp nhận.
- chạy \test_` copy output ra file→chạy `testConfig` copy output ra file`
---

## B. Google Cloud — OAuth cho Sign-In + Drive appData (sync)

### B.1 Project + API
1. https://console.cloud.google.com → **New Project** → tên `Kade` → Create → chọn project.
2. **APIs & Services → Library** → tìm **Google Drive API** → Enable.
   (Không cần bật Sheets API — sync không dùng Sheets.)

### B.2 OAuth consent screen
1. **APIs & Services → OAuth consent screen** (giao diện mới gọi là *Google Auth Platform → Branding*).
2. User type: **External** → Create.
3. App name `Kade`, support email, developer email → Save.
4. **Scopes → Add or remove scopes** → tìm và tick:
   `https://www.googleapis.com/auth/drive.appdata` → Update → Save.
   Đây là scope **non-sensitive** → không cần Google verify app, không có màn hình "unverified app" khi publish.
5. **Test users**: thêm các Gmail m sẽ dùng để test. Khi consent screen còn ở trạng thái *Testing*, chỉ các tài khoản này đăng nhập được, và token hết hạn sau 7 ngày (phải đăng nhập lại — chỉ ở Testing).
6. Khi muốn ai cũng dùng được: **Publish app**. Với scope non-sensitive, publish xong là xong, không phải nộp verify.

### B.3 OAuth client — Web
1. **APIs & Services → Credentials → Create credentials → OAuth client ID**.
2. Application type: **Web application**, name `Kade Web`.
3. **Authorized JavaScript origins** — thêm đủ:
   - `http://localhost:5000` (dev — khớp `flutter run -d chrome --web-port 5000`)
   - `http://localhost:5001` (máy hiện tại port 5000 bị app khác chiếm → chạy 5001, ERRORS E011)
   - domain thật khi deploy, vd `https://kade.example.com` (thêm sau ở Phase 3 bước 15)
   Origin phải khớp **đúng port** đang chạy, nếu không GIS báo `origin_mismatch` / popup trắng.
4. Authorized redirect URIs: để trống (GIS popup không cần).
5. Create → copy **Client ID** (dạng `1234-abc.apps.googleusercontent.com`).
6. Điền vào `KADE_WEB_CLIENT_ID` trong `dart_defines.json` (root repo, gitignored; mẫu `dart_defines.example.json`). App đọc qua `--dart-define-from-file`, không hardcode.

### B.4 OAuth client — Android
Cần **1 client cho mỗi SHA-1**. Tối thiểu 2 (debug + release), 3 nếu dùng Play App Signing.

1. Lấy SHA-1 debug:
   ```
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
      macOS/Linux:
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   Windows PowerShell:
   keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android

   File chưa có = máy chưa build Android debug lần nào. Hoặc làm bước này sau khi có apps/kade và đã `flutter run` Android 1 lần
   (rồi `cd apps/kade/android; ./gradlew signingReport` in SHA-1 luôn), hoặc tạo trước:
   keytool -genkey -v -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"

2. Lấy SHA-1 release (sau khi tạo keystore ở Phase 4 bước 18):
   ```
   keytool -list -v -keystore <path>/kade-release.jks -alias <alias>
   ```
3. Nếu dùng Play App Signing: Play Console → app → **Setup → App signing** → copy SHA-1 của *App signing key certificate*.
4. Với mỗi SHA-1: **Create credentials → OAuth client ID → Android**:
   - Name: `Kade Android debug` / `release` / `play`
   - Package name: `vn.kade.kade` (đã chốt D001; `applicationId` + `namespace` trong `apps/kade/android/app/build.gradle.kts`, đổi ở Phase 2 bước 10)
   - SHA-1: dán vào. Máy hiện tại (debug.keystore tạo 2026-08-18) agent đã đọc:
     `54:F9:E3:8D:28:67:96:BA:E0:80:DC:B1:06:1E:6C:51:CA:35:1C:14`
5. Create. **Không cần copy Client ID Android vào code** — `google_sign_in` trên Android tự khớp theo package + SHA-1.

### B.5 Kiểm tra nhanh
- Web (chạy từ `apps/kade`, Flutter 3.44.5 — E008; port phải nằm trong Authorized JavaScript origins ở B.3):
   - chrome: `flutter run -d chrome --web-port 5001 --dart-define-from-file=../../dart_defines.json`
   - edge: `flutter run -d edge --web-port 5001 --dart-define-from-file=../../dart_defines.json`
   - Cốc Cốc: `$env:CHROME_EXECUTABLE = "C:\Program Files\CocCoc\Browser\Application\browser.exe"` rồi chạy lệnh chrome ở trên.
   → Cài đặt → mục "Đồng bộ Google" → nút Google "Tiếp tục với Google" (do GIS vẽ) → popup chọn tài khoản → hiện email → bấm "Cấp quyền Drive" → popup consent scope "See, edit, create, and delete its own configuration data in your Google Drive" → Allow → "Đã cấp quyền Google Drive". (google_sign_in 7: web tách 2 bước đăng nhập / cấp quyền, D029.)
- Android debug: cài bản debug → Cài đặt → nút "Đồng bộ với Google" → bottom sheet chọn tài khoản → consent Drive → "Đã cấp quyền Google Drive" (một thao tác). Lỗi `clientConfigurationError` hoặc `canceled` ngay sau khi chọn tài khoản = SHA-1 hoặc package sai (E002); `serverClientId must be provided` = thiếu `KADE_WEB_CLIENT_ID`.
- Xem file sync đã tạo chưa: không thấy được trong Drive UI (appDataFolder ẩn). Kiểm tra qua **Drive → Settings → Manage apps** → Kade → hiện dung lượng "hidden app data".

### B.6 Xóa dữ liệu test
Drive → Settings → Manage apps → Kade → Options → **Delete hidden app data**.

## C. Deploy web — GitHub Pages (Phase 3 bước 15, D033/D034)

Repo `https://github.com/Khanq91/Kade` → site **`https://khanq91.github.io/Kade/`** (URL trong app dạng hash: `https://khanq91.github.io/Kade/#/2027/02`).
Workflow `.github/workflows/deploy-web.yml` (tên **build-and-deploy**) chạy khi push mọi branch (hoặc tab **Actions → build-and-deploy → Run workflow**):
Flutter 3.44.5 → `dart pub get` → build_runner → `flutter test` → `flutter build web --release` + `flutter build apk --debug` với 2 `--dart-define` lấy từ secrets. APK debug được lưu ở artifact của run; chỉ push `main` mới deploy web lên Pages. Agent đã viết xong; 4 việc dưới chỉ user làm được.

### C.1 Bật Pages
Repo → **Settings → Pages → Build and deployment → Source: GitHub Actions** (không chọn "Deploy from a branch").

### C.2 Secrets
**Settings → Secrets and variables → Actions → New repository secret**, tạo 2 cái (tên phải đúng):
- `KADE_CONFIG_URL` = giá trị `KADE_CONFIG_URL` trong `dart_defines.json` (URL Apps Script `/exec`, phần A).
- `KADE_WEB_CLIENT_ID` = giá trị `KADE_WEB_CLIENT_ID` (Client ID web ở B.3).

Thiếu secret nào thì build vẫn xanh, app chỉ tắt tính năng đó (remote config → chỉ asset; đăng nhập → mục Đồng bộ báo "Chưa cấu hình KADE_WEB_CLIENT_ID").

### C.3 Thêm origin vào OAuth client Web
B.3 → client `Kade Web` → **Authorized JavaScript origins → Add URI**: `https://khanq91.github.io` (đúng chữ thường, không có `/Kade`, không dấu `/` cuối) → Save. Đợi ~5 phút cho Google cập nhật.

### C.4 Chạy và kiểm tra
1. Push lên `main` (commit bước 15 đã có workflow) hoặc Actions → deploy-web → Run workflow.
2. Actions → job `build` + `deploy` xanh → link site nằm ở job `deploy` (environment `github-pages`).
3. Mở `https://khanq91.github.io/Kade/` → test theo `docs/manual-test.md` mục 3.5 (đăng nhập, sync, Kiểm tra cập nhật) và 3.1 mục 6 (Lighthouse PWA installable — chỉ có ý nghĩa trên HTTPS thật).

### C.5 Lỗi hay gặp
| Triệu chứng | Xử lý |
|---|---|
| Actions đỏ ở "Build web" / "flutter test" | Xem log job; test đỏ = code lỗi → báo agent; lỗi resolve packages → kiểm tra `pubspec.lock` root đã commit |
| Deploy đỏ "Resource not accessible" / "Pages not enabled" | C.1 chưa chọn Source = GitHub Actions |
| Trang trắng, console 404 `main.dart.js` | base-href lệch: repo đổi tên (workflow tự lấy tên repo mới, nhưng cache trình duyệt cũ → Ctrl+F5) hoặc dùng custom domain (sửa `--base-href "/"` trong workflow) |
| Bản cũ vẫn hiện sau deploy | Service worker Flutter cache: Ctrl+F5, hoặc DevTools → Application → Service Workers → Unregister; lần mở sau tự cập nhật |
| Nút Google không hiện / popup trắng / console `origin_mismatch` | C.3 chưa thêm hoặc gõ sai origin |
| "access blocked" khi đăng nhập | Consent screen còn Testing → tài khoản phải nằm trong Test users (B.2), hoặc Publish app |
| Cài đặt báo "Chưa cấu hình KADE_CONFIG_URL" / "KADE_WEB_CLIENT_ID" | C.2 thiếu secret hoặc sai tên → thêm rồi Run workflow lại |

## D. Android release — keystore, SHA-1, Play (Phase 4 bước 18, plan §5.5, §5.7)

Agent đã làm: `apps/kade/android/app/build.gradle.kts` ký release bằng `android/key.properties` nếu có (thiếu → ký debug, build vẫn chạy); mẫu `android/key.properties.example`; `.gitignore` chặn `key.properties`, `*.jks`; trang `docs/privacy.html` (privacy policy cho Play — workflow bước 15 chép vào site: `https://khanq91.github.io/Kade/privacy.html`). Phần dưới chỉ user làm được.

### D.1 Tạo keystore (một lần, giữ cẩn thận — mất là không cập nhật app được)
PowerShell, tạo thư mục ngoài repo:
```
mkdir D:\khang\keys
keytool -genkey -v -keystore D:\khang\keys\kade-release.jks -alias kade -keyalg RSA -keysize 2048 -validity 10000
```
Nhập mật khẩu keystore + key (ghi lại), tên/tổ chức tùy ý. Backup file `.jks` + mật khẩu ở nơi khác (không đưa vào repo, không Drive chung).

### D.2 key.properties
Copy `apps/kade/android/key.properties.example` → `apps/kade/android/key.properties`, điền:
```
storeFile=D:/khang/keys/kade-release.jks
storePassword=…
keyAlias=kade
keyPassword=…
```
(`git status` không được thấy file này — đã gitignore.)

### D.3 SHA-1 release → OAuth client Android "Kade Android release"
```
keytool -list -v -keystore D:\khang\keys\kade-release.jks -alias kade
```
Copy dòng `SHA1:` → Google Cloud → Credentials → Create credentials → OAuth client ID → Android: name `Kade Android release`, package `vn.kade.kade`, SHA-1 vừa copy (như B.4). Không cần copy Client ID vào code. Thiếu bước này → bản release đăng nhập báo `clientConfigurationError` (E002).

### D.4 Build
Từ `apps/kade` (Flutter 3.44.5, E008; cần `dart_defines.json` ở root để có `KADE_WEB_CLIENT_ID` làm `serverClientId`):
```
flutter build appbundle --release --dart-define-from-file=../../dart_defines.json
   → build/app/outputs/bundle/release/app-release.aab   (upload Play)
flutter build apk --release --dart-define-from-file=../../dart_defines.json
   → build/app/outputs/flutter-apk/app-release.apk        (cài thử máy thật, manual-test 4.4)
```
Log Gradle không được có "Signing with debug keys". Kiểm tra chữ ký: `keytool -printcert -jarfile build\app\outputs\flutter-apk\app-release.apk` → SHA1 phải trùng D.3.
Tăng phiên bản mỗi lần upload: `version: 1.0.0+1` trong `apps/kade/pubspec.yaml` (`+N` = versionCode, phải tăng).

### D.5 Play Console
1. https://play.google.com/console → tài khoản developer (phí 25 USD một lần) → Create app: tên `Kade`, ngôn ngữ mặc định Tiếng Việt, App, Free.
2. **Testing → Internal testing → Create new release** → upload `app-release.aab` → Google hỏi bật **Play App Signing** → chấp nhận (Google giữ khóa ký cuối; khóa D.1 thành upload key).
3. **Setup → App signing** (hoặc Test and release → App integrity) → copy **SHA-1 của "App signing key certificate"** → tạo thêm OAuth client Android `Kade Android play` với SHA-1 này (B.4). Không có bước này, bản tải từ Play đăng nhập Google fail dù bản APK local chạy tốt.
4. Thêm tester (email) vào Internal testing → link opt-in → cài từ Play → manual-test 4.4.

### D.6 Listing + Data safety (trước khi lên Production)
- Store listing: tên `Kade`; mô tả ngắn (≤ 80): "Lịch âm dương Việt Nam: ngày lễ, can chi, giờ hoàng đạo, sự kiện cá nhân đồng bộ Google Drive."; mô tả đầy đủ: lịch tháng âm + dương, chi tiết ngày (can chi, tiết khí, hoàng đạo, giờ hoàng đạo), ngày nghỉ/nghỉ bù cập nhật theo năm, sự kiện cá nhân âm/dương lặp hàng năm, nhắc trước N ngày, widget 2x2/4x2, đồng bộ qua thư mục riêng của app trên Google Drive, không quảng cáo, không máy chủ riêng.
- Ảnh: icon 512×512, feature graphic 1024×500, ≥ 2 ảnh chụp điện thoại (lịch tháng, chi tiết ngày, widget). Icon app hiện là mặc định Flutter → nên thay (`flutter_launcher_icons` hoặc thay mipmap) trước khi lên Production.
- Privacy policy URL: `https://khanq91.github.io/Kade/privacy.html` (có sau khi bước 15 deploy; nội dung `docs/privacy.html`, workflow chép vào site).
- Data safety: thu thập email/tên tài khoản Google (chỉ để đăng nhập, không gửi đi đâu); dữ liệu sự kiện lưu trên máy và trong appDataFolder Google Drive của chính user; mã hóa khi truyền (HTTPS); user xóa được ("Xóa dữ liệu trên Drive" + gỡ app); không chia sẻ bên thứ ba; không quảng cáo.
- Content rating: bảng câu hỏi → Everyone. Target audience: 18+ hoặc mọi lứa tuổi (không nhắm trẻ em).
- OAuth consent screen (B.2) khi lên Production: **Publish app** để tài khoản ngoài Test users đăng nhập được (scope drive.appdata non-sensitive → không cần verify).

### D.8 Release APK trên GitHub bằng workflow (không cần build ở máy)
Workflow `.github/workflows/release-android.yml` (D059) chạy test, build APK + AAB và phát hành khi push vào `main`. Workflow lấy phiên bản tối thiểu từ `apps/kade/pubspec.yaml`, so với các tag đã có để tăng bản vá và build number khi cần, rồi tạo tag `vX.Y.Z+N` tại commit đã build. Chạy lại cùng commit dùng lại tag đã tạo.

1. Secrets (Settings → Secrets and variables → Actions), ngoài 2 secret của phần C:
   - `KADE_KEYSTORE_BASE64`: nội dung file `.jks` mã hóa base64. PowerShell:
     ```
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("D:\khang\keys\kade-release.jks")) | Set-Clipboard
     ```
     rồi dán (một dòng dài) vào secret.
   - `KADE_KEYSTORE_PASSWORD`, `KADE_KEY_ALIAS` (= `kade`), `KADE_KEY_PASSWORD` như `key.properties`.
   Thiếu `KADE_KEYSTORE_BASE64` → workflow vẫn chạy nhưng cảnh báo và ký debug — bản đó chỉ để test, không đưa lên Play.
2. Push thay đổi lên `main`.
   ```
   git push origin main
   ```
3. Khi **Actions → release-android** thành công, vào **Releases → Assets** tải `kade-<tag>.apk` để cài hoặc `kade-<tag>.aab` để tải lên Play (D.5).
4. Kiểm tra chữ ký như D.4 (`keytool -printcert -jarfile kade-<tag>.apk` → SHA-1 trùng D.3).

Push tag `v*` vẫn phát hành theo tag đã chọn. Với tag `vX.Y.Z+N`, APK và AAB dùng `X.Y.Z+N` làm phiên bản. Để chỉ lấy artifact, vào **Actions → release-android → Run workflow** và chọn một nhánh.

### D.7 Lỗi hay gặp
| Triệu chứng | Xử lý |
|---|---|
| Gradle: "Keystore file not found" | `storeFile` sai đường dẫn (dùng `/`, tuyệt đối) |
| Workflow release-android: "::warning:: Thiếu secret KADE_KEYSTORE_BASE64" | Chưa tạo secret D.8 → APK ký debug |
| Workflow: `base64: invalid input` | Secret dán thiếu/thừa ký tự → tạo lại bằng lệnh PowerShell D.8 |
| Release không được tạo | Chạy bằng Run workflow (không tag) → chỉ có artifact; muốn Release thì push tag `v*` |
| "Signing with debug keys" trong log build release | Chưa có `android/key.properties` hoặc sai tên file |
| Bản release đăng nhập `clientConfigurationError` / `canceled` | Thiếu OAuth client Android với SHA-1 release (D.3) hoặc SHA-1 Play (D.5.3); chờ vài phút sau khi tạo |
| Play từ chối AAB "version code already used" | Tăng `+N` trong pubspec |
| Play yêu cầu privacy policy | D.6, cần bước 15 đã deploy |
