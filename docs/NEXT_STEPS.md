# What is left: Phase 8 and Phase 9

State of the working tree when this was written: Phase 7 is complete and green (121 tests, analyzer clean).
Phase 8 was only started: `assets/fonts/NotoSansGujarati-Regular.ttf`, `-Bold.ttf` and `-OFL.txt` were downloaded
from the Noto project (SIL Open Font License) but are **not yet listed in `pubspec.yaml`**. Nothing else of Phase 8
or 9 exists. Both phases were requested together by the friend ("start phase 8 and 9 both").

---

## Phase 8 – Gujarati

Goal: the whole app and every PDF can be used in Gujarati; the owner switches language in **More**.

### 8.1 Language setting
- Add a `LocaleStore` (ChangeNotifier) with `Locale`, saved in the `settings` table under key `language` (`en` / `gu`);
  **exclude `language` from backups** the same way `last_backup` is excluded in `BackupService`
  (or include it, but then restore changes the language – prefer excluding).
- `MaterialApp.locale` comes from the store; `supportedLocales` already comes from the generated class.
- More page: a "Language" tile (English / ગુજરાતી). Remove the placeholder text `moreComingSoon`.
- Default: English (friend said English first).

### 8.2 Translations (`lib/l10n/app_gu.arb`)
- About **300 keys** in `app_en.arb`. Create `app_gu.arb` with `"@@locale": "gu"` and the same keys; placeholders must
  appear in every value (`{amount}`, `{count}` …). Plurals use ICU: `{count, plural, =0{…} =1{…} other{…}}`.
- Suggested vocabulary (keep it consistent):

  | English | Gujarati |
  |---------|----------|
  | karigar | કારીગર |
  | helper | હેલ્પર |
  | khata | ખાતું |
  | lot | લોટ |
  | bill | બિલ |
  | purse / kurti / coat suit | પર્સ / કુર્તી / કોટ સૂટ |
  | good / repair / waste | સારા / રિપેર / વેસ્ટ |
  | pending | બાકી |
  | late | મોડું |
  | payment / paid | ચુકવણી / ચૂકવ્યા |
  | advance | એડવાન્સ |
  | penalty / bonus | દંડ / બોનસ |
  | cash / UPI | રોકડ / UPI |
  | overtime | ઓવરટાઇમ |
  | backup / restore | બેકઅપ / રિસ્ટોર |
  | slip | સ્લિપ |

- Keep digits Latin (0-9) and the rupee sign `₹`, as the owner reads them that way.
- `Dates.display` uses `DateFormat('dd MMM yyyy')` with the default locale. Make it locale-aware
  (`Dates.locale` set by `LocaleStore`, call `initializeDateFormatting()` once in `main`).
- Fix while translating: remove unused keys; make the delete-karigar text neutral.
- Add `fontFamilyFallback: ['NotoSansGujarati']` to the theme text styles and declare the family in `pubspec.yaml`
  (`flutter: fonts:`) so the UI looks right even on phones without a Gujarati system font.
- A test that loads the Gujarati locale and checks that every key exists and every placeholder survives
  (parse both ARB files in a plain Dart test).

### 8.3 PDFs in Gujarati (the hard part)
- The `pdf` package draws glyphs one by one and **does not do complex-script shaping**: Gujarati vowel signs and
  conjuncts come out wrong (for example the short-i sign must appear *before* its consonant).
- Chosen approach: for any string that contains Gujarati characters (U+0A80–U+0AFF), render the text to a **PNG with
  Flutter's own text engine** (`TextPainter` + `PictureRecorder`, which uses HarfBuzz) and place it in the PDF as an
  image. Pure Latin text stays real PDF text.
- Design: a small `PdfText`/shaper class used by `pdf_parts.dart`, `bill_pdf.dart` and `helper_slip_pdf.dart`
  instead of raw `pw.Text`. Because rendering is async and widgets are built synchronously, build the document
  **twice**: pass 1 records every Gujarati string (text, size, bold, colour, max width), then render them all to PNG,
  pass 2 builds with the cache. Render at 3× pixel density, show at 1/3 size.
- Tables: replace `pw.TableHelper.fromTextArray` with a `pw.Table` whose cells come from the same factory
  (`TableHelper` only takes strings). Give columns fixed widths so image cells never overflow; wrap long notes / reasons
  with a max width (~330 pt).
- Fonts for the images: load `NotoSansGujarati` (and Roboto for `₹`, check whether Noto already has U+20B9).
- Verify by rendering the PNGs in a `flutter test` (use `tester.runAsync`, write the image to a file, open it) and on the
  emulator in the PDF preview. Check: a name like "કાંતાબેન", a reason with conjuncts ("સિલાઈ ખામી"), long notes, the footer.
- Label mappers: `lib/pdf/bill_labels_l10n.dart` already builds `BillLabels` from `AppLocalizations`; add the same for
  `HelperSlipLabels` (the helper slip page currently builds them inline in `helper_slip_page.dart`).
- Names typed by the owner may be Gujarati or English; both must print.

### 8.4 Done when
- Switching to Gujarati changes every screen, dialog, snackbar, date picker and PDF; switching back works; the choice
  survives an app restart.
- New tests for locale store, ARB completeness, shaped-text cache, plus the existing 121 still pass.
- Emulator screenshots of Home, a lot, khata, helper slip and a bill PDF in Gujarati look right.
- A "Phase 8 notes" section is added to `REQUIREMENTS.md`.

---

## Phase 9 – Supabase online backup

Goal: the owner can push the backup to the cloud and restore from it, without any login screen in the app for daily use.

### 9.1 What the owner / friend must provide
- A **Supabase project**: Project URL and the **anon (public) key**.
- In the project: a **private Storage bucket** named `backups`, and **one user** (e-mail + password) created in
  Authentication. Policies on `storage.objects` for bucket `backups` that allow only authenticated users to
  `select`, `insert`, `update` (the SQL to give them is in 9.5).
- Never commit the URL/key/password to git. The app stores them on the phone only.

### 9.2 Why not "anon key only"
The data is a business ledger. With only an anon key, anyone who finds the key could read it. So the app signs in with the
owner's e-mail + password once, keeps only the **refresh token**, and uploads with the access token.

### 9.3 Service design (no extra heavy SDK; plain REST with `package:http`)
- `SupabaseConfig { url, anonKey, email }` and a `SupabaseBackupService(client: http.Client, ...)`.
- Sign in: `POST {url}/auth/v1/token?grant_type=password` body `{email, password}` headers `apikey: <anon>`.
  Refresh: `POST {url}/auth/v1/token?grant_type=refresh_token` body `{refresh_token}`. Save the **new** refresh token each time.
  The password is typed once and **not stored**.
- Upload: `POST {url}/storage/v1/object/backups/<name>` with headers `Authorization: Bearer <access>`, `apikey`,
  `x-upsert: true`, `Content-Type: application/json`. Use two names: `latest.json` (always replaced) and a dated copy
  `Gayatri-Handicraft-backup-YYYY-MM-DD.json` (keep the last N, e.g. 14, delete older ones).
- List: `POST {url}/storage/v1/object/list/backups` body `{prefix:"", limit:100, sortBy:{column:"created_at", order:"desc"}}`.
- Download: `GET {url}/storage/v1/object/authenticated/backups/<name>`.
- Restore reuses `BackupService.inspect / restore` (same confirmation dialog as the file restore).
- Errors to handle with clear messages: no internet, wrong password, expired session, bucket missing / policy denied,
  file too large, server 5xx. Never lose local data on any failure.
- Store config in the `settings` table (`supabase_url`, `supabase_anon_key`, `supabase_email`, `supabase_refresh_token`)
  and **exclude these keys from the backup file** (otherwise the secrets would travel inside backups).
  Also record `last_online_backup`.

### 9.4 UI
- More → **Online backup** page: fields URL, anon key, e-mail, password (password field only used when signing in);
  buttons *Sign in & test*, *Back up now*, *Restore from online*, *Sign out*; shows last online backup date and a list of
  online copies to choose from. A switch "Back up automatically when I open the app (once a day, if online)" is optional;
  start without it.
- Home backup reminder should consider **either** a file backup or an online backup as "backed up".
- All strings in `app_en.arb` and `app_gu.arb` (do Phase 8 first or add both languages as you go).

### 9.5 Supabase setup SQL (give this to the owner)
```sql
-- Bucket (or create it in the dashboard as PRIVATE)
insert into storage.buckets (id, name, public) values ('backups', 'backups', false)
on conflict (id) do nothing;

create policy "owner reads backups"   on storage.objects for select to authenticated using (bucket_id = 'backups');
create policy "owner writes backups"  on storage.objects for insert to authenticated with check (bucket_id = 'backups');
create policy "owner updates backups" on storage.objects for update to authenticated using (bucket_id = 'backups');
create policy "owner deletes backups" on storage.objects for delete to authenticated using (bucket_id = 'backups');
```
Also turn **off** public sign-ups in Authentication settings so nobody else can create a user.

### 9.6 Tests
- Unit tests with `package:http/testing.dart` `MockClient`: sign-in success / wrong password, token refresh and saving the
  new refresh token, upload sends the right URL, headers and body, list parsing, download, pruning of old copies,
  each error case.
- Widget test with a fake service: sign in, back up now, restore from list with the confirmation dialog.
- Manual check needs a real Supabase project; if none is available say so clearly in the report and test with the fake.

### 9.7 Done when
- Online backup and restore work against a real Supabase project (or are clearly marked as only tested with fakes).
- Secrets are not in git, not in the backup file, not in logs.
- `REQUIREMENTS.md` has "Phase 9 notes" and this file is updated.

---

## After Phase 9 (release checklist)
- Real logo (`assets/logo.png`) and shop address.
- App icon and launcher name "Gayatri Handicraft".
- Release build: `flutter build apk --release` (or an app bundle), create a keystore, keep it safe and **out of git**.
- Install on the owner's phone, enter real data, make the first backup.
