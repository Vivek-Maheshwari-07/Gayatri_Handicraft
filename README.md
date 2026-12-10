# Gayatri Handicraft – Purse / Kurti / Coat-suit Manager

Android app (Flutter) for a small handicraft business. One owner, no login, all data stays on the phone.

The owner gives raw material to women **karigars** (outside workers) who make purses, kurtis and coat suits.
Pieces come back over several days, are paid **per piece**, and advances carry forward. The app keeps the
**khata** (account) of every karigar, makes **bills**, and also tracks shop/godown **helpers** who are paid **per hour**.

> **Taking over this project?** Read, in this order:
> 1. [docs/PROJECT_CONTEXT.md](docs/PROJECT_CONTEXT.md) – the whole story: who we build for, how we work, every decision, what is done, gotchas.
> 2. [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) – business rules, calculations, build order, per-phase notes.
> 3. [docs/NEXT_STEPS.md](docs/NEXT_STEPS.md) – exactly what is left (Phase 8 Gujarati, Phase 9 Supabase) with design decisions.
> 4. [CLAUDE.md](CLAUDE.md) – short rules for an AI coding assistant working in this repo.

## Status

| # | Phase | State |
|---|-------|-------|
| 1 | Project, database, app shell, karigar list and form | done |
| 2 | Lots with item lines and bill numbers | done |
| 3 | Receipts: good / repair / waste, reasons | done |
| 4 | Payments, penalty / bonus, karigar khata and balance | done |
| 5 | Bill PDF, day slip, shop details and logo | done |
| 6 | Helpers: hours, overtime, payments, slips | done |
| 7 | Home dashboard, reports, backup and restore (file) | done |
| 8 | Gujarati translation (UI and PDFs) | done |
| 9 | Supabase online backup | done (tested with mocks; needs real project check by owner) |

152 automated tests pass and `flutter analyze` is clean at the end of Phase 10. Every phase was also
checked by hand on the Android emulator.

## Features

- **Karigars** – name, phone, village, notes, active / inactive. Full history always stays.
- **Lots** – one lot = one bill: bill number (suggested next number), dates, optional raw-material amount,
  many item lines (type, name, variety, size, quantity, rate). Late lots are flagged.
- **Receipts** – many per lot, one per day: good / repair / waste quantities with a defect reason.
  Only good pieces are paid. Repair pieces stay pending until they return as good.
- **Khata** – payments (cash / UPI, optional bill link), penalty and bonus with a reason, running balance.
  Negative balance = advance, carried forward.
- **Bill PDF** (per lot) and **day slip PDF** – shop name, address, logo, items, receipts, payments, previous
  balance and amount still due. Share or print.
- **Helpers** – hours per day (+ overtime at the same rate), payments and advances, slip PDF for any date range.
- **Home** – to pay karigars, advances, to pay helpers, open lots, pending pieces, received today, late lots,
  who is owed most, backup reminder.
- **Reports** – today / last 7 days / this month / last month / any dates.
- **Backup** – one JSON file, shared (Drive, WhatsApp, e-mail) or saved to the phone; restore replaces everything
  after a confirmation, all-or-nothing.

## Tech

- Flutter / Dart, Android only. UI package `material_ui` (`import 'package:material_ui/material_ui.dart'`).
- State: `provider` + small `ChangeNotifier` stores. Data: `sqflite` (schema v1, foreign keys on).
- Money is stored as integer **paise**; dates as `yyyy-MM-dd` text; helper hours as decimals (pay counted from whole minutes).
- Localisation: `flutter gen-l10n` from `lib/l10n/*.arb` (English is the template).
- PDF: `pdf` + `printing`; bundled Roboto fonts (for the rupee sign).
- Backup: `share_plus`, `file_picker`, `path_provider`.
- Tests: `flutter_test` + `sqflite_common_ffi` (in-memory database).

## Run it

```powershell
flutter pub get
flutter gen-l10n          # after any change to lib/l10n/*.arb
flutter analyze
flutter test
flutter run -d <emulator-or-phone>
```

Requirements: Flutter SDK (Dart `^3.14`), Android SDK, JDK 21. An Android emulator is enough for testing.

If the Android build fails with *"Could not close incremental caches"* make sure
`kotlin.incremental=false` is in `android/gradle.properties` (it is already set; needed when the pub cache and the
project are on different drives).

## Code map (`lib/`)

| Folder | What is in it |
|--------|---------------|
| `core/` | `money.dart`, `dates.dart`, `hours.dart`, `phone.dart`, `theme.dart` |
| `data/` | models and repositories (SQL lives only here): karigar, lot, receipt, ledger, bill, helper, report, backup |
| `state/` | `ChangeNotifier` stores used by the screens |
| `ui/` | screens, one folder per area (`karigar`, `lot`, `khata`, `bill`, `helper`, `home`, `report`, `backup`, `shop`, `widgets`) |
| `pdf/` | PDF builders (`bill_pdf`, `helper_slip_pdf`, shared `pdf_parts`) and label mappers |
| `l10n/` | `app_en.arb` and the generated localisation classes |

## Still needed from the owner

- The real **shop address** (More → Shop details). The emulator copy has test text.
- The **Gayatri Mata logo** picture: replace `assets/logo.png` (same file name). It is a temporary "GH" monogram now.
- For Phase 9: a **Supabase project** (URL + anon/publishable key) and one e-mail/password user for the owner.

## Supabase setup (for online backup)

1. Create a free Supabase project. In **Project Settings → API** (or **API Keys**), copy the **Project URL** (`https://....supabase.co`) and the **anon / publishable** key.
2. In **Authentication → Users**, create one e-mail/password user for the owner. In **Authentication → Sign In / Providers**, turn **off** public sign-ups so nobody else can create an account.
3. In **SQL Editor**, run the SQL below to create the private `backups` bucket and policies:

```sql
insert into storage.buckets (id, name, public) values ('backups', 'backups', false)
on conflict (id) do nothing;

create policy "owner reads backups"   on storage.objects for select to authenticated using (bucket_id = 'backups');
create policy "owner writes backups"  on storage.objects for insert to authenticated with check (bucket_id = 'backups');
create policy "owner updates backups" on storage.objects for update to authenticated using (bucket_id = 'backups');
create policy "owner deletes backups" on storage.objects for delete to authenticated using (bucket_id = 'backups');
```

4. In the app, open **More → Online backup**, enter the URL, key, e-mail and password, and tap **Sign in & test**.
