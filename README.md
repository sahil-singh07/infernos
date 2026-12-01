# Infernos MVP Arena 2.0 — upgrade existing deployment

Existing URLs:
- Frontend: https://infernos-mvp-arena.pages.dev/
- Backend: https://infernos-8z8b.onrender.com

Use the existing GitHub repository, Neon database, Render service and Cloudflare Pages project. No new service or paid plan is required. The upgrade is source code, not a compiled app; full Maven/Flutter builds and real browser testing are still required. Native Android/iOS source scaffolding remains available via frontend/setup-platforms.sh, but the free distribution path is the PWA. Web push is not implemented for native binaries.

## 1. Save a backup first

In the current live app, sign in, download Full Backup, and keep the JSON privately. Also download the leaderboard Excel. In Neon SQL Editor (https://console.neon.tech/) run:

```sql
SELECT COUNT(*) AS matches FROM matches;
SELECT COUNT(*) AS player_performances FROM performances;
SELECT SUM(mvp) AS total_mvp FROM performances;
```

Keep these three results. Do not use Restore Backup during the upgrade. Existing backups are version 1 and contain active matches/points only, not recycle bin, audit entries or notification subscriptions. V2 retains that format and its replace-all-active-matches behavior. To retain the extra tables independently, use a database-level backup (e.g. pg_dump if available); keep it private. Restore doesn't recover matches already deleted before V2.

Record the current GitHub commit and Cloudflare deployment ID for rollback. If Render auto-deploy is on, disable it temporarily while reviewing changes. Do not change the existing JWT secret, database credentials or admin password.

## 2. Apply additive SQL migration in Neon

Open your EXISTING project, production branch and database. Select SQL Editor. Open `migrations/V2.sql` from this ZIP and paste the whole file. Run it. It only creates three additional tables and two indexes. It is repeatable, and the same DDL is also appended to `backend/src/main/resources/schema.sql` for startup. No existing matches or performance rows are modified.

Verify:
```sql
SELECT table_name FROM information_schema.tables WHERE table_schema='public' ORDER BY table_name;
SELECT COUNT(*) AS matches FROM matches;
SELECT COUNT(*) AS player_performances FROM performances;
SELECT SUM(mvp) AS total_mvp FROM performances;
```
Expected: original tables `matches`, `performances`; new tables `admin_activity`, `deleted_matches`, `push_subscriptions`. Counts and total points should match pre-upgrade results.

## 3. Upload replacement source files to existing GitHub repository

Extract ZIP on Mac. The outer folder contains `backend`, `frontend`, `migrations`, `.github`, templates and README. Do not upload the ZIP itself or nest a second project folder in your repository. Use your current repository, not a new one. This package is based on the original V1 ZIP plus the production CORS fix; compare against any other edits you made on GitHub. The intended replacement files are listed in `REPLACEMENT_FILES.txt`. No credentials are included.

Recommended: open your existing repo in GitHub, create a branch `v2-upgrade` from `main`, then replace the listed files using Add file → Upload files / Create new file. For `.github/workflows/` explicitly create the two workflow files in their exact paths (hidden directories may not upload via Finder). Commit all files, review the changes, then merge the branch into main. Alternatively use Git on your Mac (no local build required): clone your existing repo, copy only the listed files into the matching paths, commit, push. Don't initialize a new Git repository or overwrite unrelated customizations.

On GitHub → Settings → Secrets and variables → Actions → Variables, confirm repository variable `API_BASE` equals `https://infernos-8z8b.onrender.com` (no slash, no `/api`).

## 4. Run the Java cloud test first

GitHub → Actions → Check Java backend → Run workflow → main. This runs `mvn -B test` using Java 21, including existing validation tests and the new H2 integration test (create/delete/undo/replace/audit). No live Neon data is touched. If this fails, stop and inspect logs. This workflow is included because the generation environment did not have Maven/Flutter installed.

## 5. Deploy backend on existing Render service

https://dashboard.render.com/ → Infernos service → Environment. Retain existing JDBC_DATABASE_URL, DB_USER, DB_PASSWORD, ADMIN_USER, ADMIN_PASSWORD, JWT_SECRET. Ensure `ALLOWED_ORIGIN=https://infernos-mvp-arena.pages.dev` (no slash). Runtime remains Docker, root directory `backend`, Dockerfile `./Dockerfile`, health check `/api/health`, free instance. Do not import render.yaml as a new Blueprint: it is only a reference for initial deployments and may create a second service.

Manual Deploy → Deploy latest commit. Check logs for successful Maven package and Spring startup. Then open:
- https://infernos-8z8b.onrender.com/api/health
- https://infernos-8z8b.onrender.com/api/leaderboard
- https://infernos-8z8b.onrender.com/api/snapshot

Snapshot should contain `ranks` and `matches` with your existing data. Test CORS on Mac:
```bash
curl -i -X OPTIONS -H 'Origin: https://infernos-mvp-arena.pages.dev' -H 'Access-Control-Request-Method: POST' -H 'Access-Control-Request-Headers: content-type' 'https://infernos-8z8b.onrender.com/api/auth/login'
```
Expect successful 2xx and access-control-allow-origin for your Pages domain. Verify existing frontend still works before deploying the new frontend.

## 6. Optional free browser push setup

Uses Web Push + VAPID (Java library), not a paid SMS or notification API. Leave this off until backend and frontend work; without keys match uploads still work. With Node.js/npm available on Mac run:
```bash
npx --yes --package web-push web-push generate-vapid-keys
```
If Node isn't installed, install from https://nodejs.org/ or `brew install node`. This is just for key generation, not a local app build. Never commit the private key. Add three variables in Render Environment:
- `VAPID_PUBLIC_KEY`: generated public key
- `VAPID_PRIVATE_KEY`: generated private key
- `VAPID_SUBJECT`: `mailto:YOUR_REAL_EMAIL` (replace with your email)
Save and redeploy. Keep these keys stable across releases. Open `/api/push/key`; it should expose only the public key. On the phone open app → Enable alerts → Allow. On iPhone use installed Safari home-screen app, iOS 16.4 or newer. The app provides a Disable alerts control. Admin → Send test notification queues a broadcast to subscribed devices; it is not proof of delivery. Match create/replace/delete/undo/restore queue notifications after database commit. Delivery is best effort: Render sleep/restarts, browser permissions, OS settings or provider limitations can prevent it. No scheduled background processing or delivery guarantees. Maximum 200 subscriptions; known push provider endpoints only; expired subscriptions removed on 404/410. Native binaries show no Web Push controls.

## 7. Build frontend on GitHub Actions (no local build)

Actions → Build Infernos Flutter Web → Run workflow → main. The included workflow pins Flutter 3.32.8, runs analyze, builds web with the existing backend URL, disables Flutter-generated service worker, bundles web rendering resources locally, generates an asset list and versioned offline shell, and uploads `infernos-web` artifact. Download the artifact within 2 days after a successful run. Do not upload the source project ZIP to Pages.

## 8. Update existing Cloudflare Pages project

https://dash.cloudflare.com/ → Workers & Pages → infernos-mvp-arena → Create deployment → Production. Upload the downloaded `infernos-web.zip` artifact (or extract and upload the folder whose root contains index.html, main.dart.js, manifest.json, sw.js, pwa.js, icons and assets). Deploy to the SAME project, not a Worker or another Pages project. Your existing URL remains https://infernos-mvp-arena.pages.dev/.

On your Mac, open the live site and Chrome DevTools → Application → Service workers → Unregister any old Flutter worker; Application → Storage → Clear site data. Reload once. On Android Chrome clear old site data if needed. This clears browser cache, not Neon data. The new worker caches the built static app only; admin API responses, JWT, passwords and backups aren't cached. Public snapshot is separately stored in device preferences. On subsequent offline launches after a successful online load, the last public data is shown with last sync time; admin operations require internet. A new deployment activates once the worker successfully precaches the new build; close/reopen or reload once to switch to it. If the user was offline before installing the new build, old cached content may still be shown. Don't add a second service worker or a reload loop.

## 9. Live acceptance checklist

- Existing match counts and totals unchanged; leaderboard shows the same values.
- Leader cards, rank movement, averages, recent 5, consistency visible. Tap player for chart/profile; Compare tab for two players.
- Sign in as admin using existing credentials. Upload a NEW sample ID not present in database. Verify cumulative totals and duplicate prevention. Delete the new sample and check rankings revert; Admin → Deleted matches → Undo → Confirm; verify totals return. Delete it again to leave the original season data unchanged. The deleted sample remains in recycle bin and audit trail (by design).
- Download Excel and version 1 JSON backup. Do not restore on production just to test it.
- Toggle theme and refresh. Theme preference persists.
- Load leaderboard online once, close/reopen after disabling internet. Cached snapshot should be marked as saved data. Reconnect and refresh to sync. Offline writes are not supported.
- Install App button: on eligible Chrome/Edge opens install prompt; otherwise shows browser-specific instructions. Safari on iPhone uses Share → Add to Home Screen. Browser controls actual eligibility and prompt display; app cannot force it. Check manifest and service worker in DevTools if unavailable.
- If VAPID configured, enable alerts on test phone, background app, then admin sends test. Delivery can vary; confirm on real Android/iOS devices.

## 10. Analytics definitions

- Overall rank: SQL RANK by cumulative MVP (ties share rank, next rank skips).
- Rank movement: compare current rank with rank before latest active match, ordered by match date and then match ID. New players get NEW, no movement gets dash; first match has no previous ranking. Corrections and deletions recalculate historically; this is not an immutable rank-change log.
- Average: cumulative match MVP / appearances; zero-point appearances count.
- Recent form: last five appearances, most recent first.
- Consistency: population standard deviation of match MVP divided by positive mean (CV); score = 100 / (1 + CV). Requires at least 3 appearances and positive mean; otherwise N/A. A steady player with identical positive scores gets 100. This is a custom stability metric, not a CricHeroes official metric, and does not measure skill or reward higher totals by itself.
- Category leader cards: max total in each category, all tied leaders displayed.
- Player chart: MVP points in each appearance in chronological order, includes negative scores.
- Existing season remains 2027; original match validation remains in place.
- Undo: saves deleted match + all scores in separate table in same transaction; undo restores if the ID is free. Re-uploading a deleted ID replaces its recycle-bin entry. Old V1 deletions cannot be recovered without an older backup. Audit records only V2 match actions (create/replace/delete/undo/restore), latest 200 displayed; no passwords/tokens recorded.

## 11. Rollback

If Render or Cloudflare fails, roll back Cloudflare Pages to previous successful deployment and redeploy previous GitHub backend commit in Render. The migration is additive: old backend can still read existing active tables; do not drop new tables. Important: avoid match writes during rollback or the V1 app may permanently delete matches and bypass V2 audit. Keep V2 recycle-bin records intact. GitHub Actions workflow files can be reverted separately. If the frontend's service worker still serves V2 after rollback, clear site data/unregister worker. Only use Restore Backup if you actually need to replace active data; it is not part of ordinary rollback.

## 12. Hosting and validation limits

No paid infrastructure added: existing free Render, Neon, GitHub Actions and Cloudflare Pages. Quotas and terms can change; the new static offline cache may take additional bandwidth/storage, and browser push uses Render resources. No guarantee of permanent free hosting. The application was not deployed to your accounts and Maven/Flutter compilers were not available in the authoring environment. Java syntax parse, JS syntax, XML/JSON/YAML parsing and ZIP integrity were checked; dependency resolution, application integration tests and actual browser/phone behavior are pending. Actual live GitHub edits after the original ZIP were not available, so compare any customized files before replacing.
