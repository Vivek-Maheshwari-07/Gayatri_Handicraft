# What is left: Phase 9

State of the working tree when this was written: Phase 8 is complete and green (129 tests, analyzer clean).
Only Phase 9 (Supabase online backup) remains.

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
