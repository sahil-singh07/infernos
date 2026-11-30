# Infernos MVP Arena — 2027

Java 21 / Spring Boot + Flutter (Android, iOS, installable web app). No API subscription needed. This is a source project, not an already deployed service or signed APK. The source was assembled in an environment without Flutter, Maven or Docker, so build and integration verification must be performed on your Mac. No real player data is included.

## 1. Mac local setup
Install Homebrew if you do not have it (https://brew.sh), then:

```sh
brew install openjdk@21 maven
brew install --cask flutter
export JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
mvn -version
flutter doctor
```
Unzip and open the project in Terminal. Start backend in terminal 1:

```sh
cd backend
export ADMIN_USER=admin
export ADMIN_PASSWORD='replace-with-your-own-long-password'
export JWT_SECRET="$(openssl rand -hex 32)"
export ALLOWED_ORIGIN=http://localhost:3000
mvn spring-boot:run
```
Local defaults use H2 file database `backend/data/infernos` (persistent on your Mac). Do not set production secrets in source control. Terminal 2, from project root:

```sh
cd frontend
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define=API_BASE=http://localhost:8080
```
Admin tab -> sign in -> download template or upload `templates/Match_001_example.xlsx` using ID INF-001, date 2027-01-01, opponent Demo. Confirm preview. Rankings should show three sample players. Retry same ID: expected HTTP 409. Delete example before real use. Open `http://localhost:8080/api/health` to check backend. No actual 2027 matches are seeded.

## 2. Go live for no subscription cost (subject to free tier availability)
Use only free plans; do not select paid upgrades. Review current quotas and payment requirements when signing up: https://neon.com/pricing ; https://render.com/docs/free ; https://pages.cloudflare.com/ . Free plans may change or sleep, so zero cost is a target, not a lifetime guarantee. No purchased domain needed.

### A. GitHub
Create an empty private repository at https://github.com/new . From project root:
```sh
git init
git add .
git commit -m 'Infernos MVP Arena'
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/infernos-mvp-arena.git
git push -u origin main
```
Authenticate with GitHub CLI or a personal access token, not your account password. Do not commit secrets or real match backups.

### B. Neon PostgreSQL
1. Create a free account at https://console.neon.tech/ and a project/database.
2. Copy host, database, role and password from Connect. Use the direct host (or supported pooled connection) with SSL.
3. Convert to JDBC format `jdbc:postgresql://YOUR_HOST/YOUR_DATABASE?sslmode=require`. Store role separately as DB_USER and password as DB_PASSWORD. Schema is created automatically by Spring Boot.

### C. Render backend
1. Sign into https://dashboard.render.com/ and create a Blueprint using your GitHub repository and `render.yaml`. Alternatively create a Docker Web Service, root directory `backend`, Free instance type, Dockerfile `./Dockerfile` relative to that root, health `/api/health`.
2. Supply JDBC_DATABASE_URL, DB_USER, DB_PASSWORD, ADMIN_PASSWORD (strong unique 12–72 byte password), and ALLOWED_ORIGIN. Initially use your intended `https://YOUR-PAGES-PROJECT.pages.dev`, and correct it once Pages is created. If creating manually, set JWT_SECRET from `openssl rand -hex 32` and ADMIN_USER=admin. Never put secrets in Flutter.
3. Deploy and copy actual HTTPS service URL, e.g. `https://infernos-mvp-api.onrender.com` (example only). Verify `/api/health` and `/api/leaderboard`.
4. Free Render instances can sleep; first request may be slow. Do not store data on Render local disk; all match data belongs in Neon.

### D. Cloudflare Pages frontend
From project root on your Mac:
```sh
cd frontend
flutter pub get
flutter build web --release --dart-define=API_BASE=https://YOUR-RENDER-SERVICE.onrender.com --pwa-strategy=none
```
Use a current Flutter stable release supporting the option above; if removed in your version, omit the option and check that only the supplied `sw.js` is registered. In Cloudflare dashboard -> Workers & Pages -> Create -> Pages -> Direct Upload. Choose a project name and upload contents of `frontend/build/web` (the output folder). Use the resulting HTTPS URL as Render ALLOWED_ORIGIN, exactly with no trailing slash. Redeploy backend after the environment change. Upload a new build to Pages whenever frontend source changes. Native app builds use the same API URL.

### E. Install on phones
Android (including OnePlus): open actual Pages URL in Chrome, menu -> Install app or Add to Home screen. iOS: open in Safari, Share -> Add to Home Screen (enable Open as Web App if displayed). Internet needed for rankings/uploads. This PWA is the zero-cost option, not an App Store native build. Share the URL with the team. The admin tab requires login, public rankings do not.

## 3. Native Android and iOS (optional)
Generate standard native scaffolding once with `cd frontend && ./setup-platforms.sh`. The ZIP includes Flutter source and this script, not generated platform SDK files. For Android install Android Studio and SDK, run `flutter doctor --android-licenses`, then:
```sh
flutter build apk --release --dart-define=API_BASE=https://YOUR-RENDER-SERVICE.onrender.com
```
APK: `build/app/outputs/flutter-apk/app-release.apk`. Configure your own release signing for durable distribution; generated projects may use debug signing until configured. On iOS install Xcode and CocoaPods, run `flutter doctor`, open `ios/Runner.xcworkspace`, choose signing team, then `flutter run -d YOUR_DEVICE_ID --dart-define=API_BASE=https://YOUR-RENDER-SERVICE.onrender.com`. Personal Apple signing may permit limited own-device testing; TestFlight/App Store team distribution normally requires paid membership. PWA avoids this. Native default icons are generated by Flutter; web icon is supplied.

## 4. Match workflow and rules
Download blank template from admin tab (or use the bundled template). First sheet, row 1, exact columns: Name | MVP Points | Batting Points | Bowling Points | Fielding Points. One row per player who appeared, even if all values are zero. Enter numbers (not formulas), including negative points if the source has them, max four decimals. Use consistent spelling; case and repeated whitespace are normalized, different spellings are not auto-merged. Total MVP is imported as supplied and is not assumed equal to category sum. Date must be in 2027. Use a stable unique match ID, ideally CricHeroes match ID or INF-001 etc; duplicate IDs are rejected transactionally, but entering a different ID for the same match can double-count it. Preview validates data but does not commit; Submit saves. Match history -> Replace Excel updates entire record, Delete removes and recalculates. Tied MVP totals share rank. Category sorting retains overall MVP rank. Tap a name for match history, average and best MVP plus bars indicating magnitude of match points. Export Excel generates the latest cumulative totals on demand; there is no separate continuously written cloud workbook. Uploaded original files are not archived, only parsed match records.

## 5. Backups and security
Admin -> Download full backup saves JSON of all match data; keep it in your own Files or Drive. Restore replaces all matches atomically after explicit confirmation, so save a backup first. Excel leaderboard is a human-readable summary, not a restorable backup. Admin JWT expires after one hour and is held only in memory (reload requires sign-in). All write routes require a valid signed token; no public registration. HTTPS in production. Public read access is intentional; obtain team consent before publishing player names. No built-in login rate limiter: use a strong password and consider provider rate limiting before public distribution. Restrict restore to trusted backups. Original source scores are stored in PostgreSQL; backup does not include credentials. API errors and network failures are shown in app; refresh after a timed-out write before retrying.

## 6. Acceptance checks before sharing
- Verify API health, empty leaderboard, admin login and incorrect password.
- Upload sample file as INF-001; totals Harry 85.5, Alex 75, Sam 0; matches played 1 each.
- Upload same file as INF-002 (different test match): Harry 171 and 2 matches. Same ID again returns 409.
- Replace INF-002, delete it, confirm totals roll back; test negative/decimal points and blank cells.
- Export Excel, download backup, delete a test match and restore; verify original values.
- Verify unauthenticated POST /api/admin/matches gives 401; no admin token is embedded in web build.
- Restart Render service and confirm records survive in Neon. Open Pages on Android and iOS, install, upload from Files, refresh from a second phone.
- Delete test matches before season begins.

## 7. API
GET /api/health, /api/leaderboard, /api/matches, /api/players?name=Harry, /api/template, /api/leaderboard/export. POST /api/auth/login JSON {username,password}. Protected: POST /api/admin/preview multipart (id,date,opponent,file); POST /api/admin/matches JSON preview; PUT or DELETE /api/admin/matches/{id}; GET /api/admin/backup; POST /api/admin/restore. JDBC transactions and primary keys prevent partial or duplicate-ID writes. A fixed 2027 season, public viewers, no player accounts, no push notifications, no original upload archive, no OCR, no offline sync are deliberate scope choices. See source for exact contract.
