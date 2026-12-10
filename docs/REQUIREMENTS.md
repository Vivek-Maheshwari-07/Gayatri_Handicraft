# Gayatri Handicraft – Purse / Kurti / Coat-suit Manager

Android app (Flutter), single owner, data stored on the phone. English first, Gujarati later.

See also: [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) (full hand-over) and [NEXT_STEPS.md](NEXT_STEPS.md) (what is left).

## Business in one paragraph
The owner gives raw material to women karigars (outside workers). A lot is, for example, "50 purses". The karigar returns finished pieces over several days at a per-piece rate agreed when the lot is given. Money is paid at any time (also in advance). Some pieces come back defective: repairable ones are fixed and returned, the rest are waste and are not paid. Separately there are 4 to 8 helpers who work in the shop or godown and are paid per hour.

## Decisions (from the owner's answers)

### Karigar
- Fields: name, phone, village or area, notes. Can be made inactive. Full history always stays visible.
- One karigar can work on purses, kurtis and coat suits.

### Items
- No fixed item master. Name is typed by hand each time, plus variety and size, and a category (Purse, Kurti, Coat suit, Other).
- Rate is typed by hand for every item line of a lot. The app suggests the last rate used for the same name.
- Quantity unit is piece.

### Lot (this is also the "bill")
- Per karigar, bill number typed by hand. The app suggests last number + 1 for that karigar, owner can change it.
- A lot has many item lines (different purse varieties), issue date, due date, optional raw material amount, notes.
- Raw material amount is shown on the bill. It is **not** deducted from earnings.
- Late lots are shown as "late" in lists (no phone notification).

### Receiving pieces back
- Many receipts per lot, one per day. Each receipt has lines per item with: good quantity, repair quantity, waste quantity, and a defect reason.
- Repair pieces go back to the karigar and stay pending until they return as good.
- Waste pieces are not paid. Raw material loss is **not** charged.
- A lot is finished when nothing is pending. Short delivery is not closed manually; the pieces will arrive.

### Money
- One account (khata) per karigar. Payments can be made at any time, cash or UPI, with an optional link to a bill number.
- Penalty or bonus entries are typed by hand with a reason.
- Advances carry forward: the balance can be negative.
- Bills show the karigar's previous balance or advance.

### Bill (PDF)
- For the owner's own record. Shop name Gayatri Handicraft, phone 6352077465, address, logo.
- One bill per lot, listing item lines, every receipt and payment, deductions, previous balance, and the amount still due.
- A slip for a single day can also be made.

### Helpers
- 4 to 8 helpers added by hand. Name, phone, rate per hour.
- Daily entry of hours worked (overtime hours too, same rate).
- Payments and advances at any time. Slip or bill for a date range.

### App
- Android only, Android emulator for testing.
- No PIN or lock.
- Backup: first a backup file that can be shared to Google Drive; later online sync with Supabase.
- English first, then Gujarati (all text goes through localisation files from day one).

## Calculations

All money is stored in paise (integer). Hours are stored as decimals.

```
earned(karigar)      = sum(good_qty * rate)           over all receipt lines of all lots
adjustments(karigar) = sum(bonus) - sum(penalty)
paid(karigar)        = sum(payments)
balance(karigar)     = earned + adjustments - paid
   > 0  owner has to pay the karigar
   < 0  advance, will be adjusted against the next earnings
   = 0  settled

pending(item line)   = issued - good - waste          (repair pieces are still pending)

helper earned        = sum((hours + overtime_hours) * rate_per_hour_on_that_day)
helper balance       = helper earned - helper payments
```

## Build order

1. Project, database, app shell, karigar list and form - **done**
2. Lots with item lines and bill numbers - **done**
3. Receipts: good, repair, waste, reasons - **done**
4. Payments, penalties, karigar khata and balance - **done**
5. Bill PDF with shop details and logo - **done**
6. Helpers: hours, payments, slips - **done**
7. Home dashboard, reports, backup and restore - **done**
8. Gujarati translation - **done**
9. Supabase online backup - **done**

## Still needed from the owner
- Address text for the bill (More > Shop details).
- Logo file: replace `assets/logo.png` with the Gayatri Mata picture (same name). A GH monogram is used until then.
- For Phase 9: Supabase project URL, anon key and one e-mail/password user.


## Phase 5 notes (bill PDF)
- Lot bill: item lines, every receipt (with defect reason), payments / penalties / bonus linked to the bill, and a money summary.
  Previous balance = the rest of the khata (other bills, unlinked payments), so the total always equals the karigar's real balance.
- Day slip: one day of the khata (receipts, payments, penalty/bonus) with balance before and after.
- PDF is drawn with the `pdf` package; shared or printed through `printing`. Roboto (bundled) supplies the Rs sign.
- Logo: `assets/logo.png` (temporary GH monogram). Replace the file with the Gayatri Mata picture, same name.
- Address: More > Shop details (stored in the settings table).
- Gujarati bills need a Gujarati font bundled in Phase 8.

## Phase 6 notes (helpers)
- Helpers are shop/godown workers, kept apart from karigars. Each has a rate per hour, phone, notes, active/inactive.
- Hours: one entry per helper per day (choosing a day that already has hours opens it for changing). Normal + overtime hours,
  overtime paid at the same rate. The day's rate is copied into the entry, so changing a helper's rate later does not alter old days.
- Pay for a day = round(total hours x 60) minutes x rate / 60, rounded to the nearest paisa. Hours can be decimals (7.5, 8.25).
- Payments (cash/UPI) can exceed what is earned; the extra is an advance carried forward, same as karigars.
- Slip: pick any date range (default last 7 days). Shows days worked, payments, previous balance, earned, paid and balance now.
- A helper with hours or payments cannot be deleted; mark inactive instead.
- Home shows the total owed to helpers.

## Phase 7 notes (dashboard, reports, backup)
- Home: money cards (to pay karigars, advances, to pay helpers), open lots, pieces pending, pieces received today,
  late lots (most overdue first, tap opens the lot), top karigars who are owed money.
  A lot is late when its due date has passed and pieces are still pending; a lot due today is not late yet.
- Backup reminder card on Home when there is data and no backup was made in the last 7 days.
- Reports (Home icon or More): Today, Last 7 days, This month, Last month, or chosen dates. Both end days count.
  Shows pieces (good / repair / waste), karigar work (good x rate + bonus - penalty), paid to karigars,
  helper hours, wages and payments, cost of work and money paid out, with a row per karigar and helper.
- Backup file: one JSON file (`Gayatri-Handicraft-backup-<date>.json`) holding every table. "Back up and share" opens the
  Android share sheet (Drive, WhatsApp, e-mail); "Save to phone" lets the owner choose where to save.
  The date of the last backup is kept on the phone (not inside the file).
- Restore: choose a file, the app checks it and shows its date and counts, then replaces everything after a confirmation.
  It runs in one transaction, so a bad file changes nothing. Files from a newer app version are refused.
- Android build: `kotlin.incremental=false` in android/gradle.properties (plugins on C:, project on D:).

## Phase 8 notes (Gujarati)
- Language setting (`en` / `gu`, default `en`) is stored in `settings` under key `language` via `SettingsRepository` and `LocaleStore`, loaded before `runApp` so the choice survives restarts.
- `BackupService` excludes both `last_backup` and `language` on export and restore (and ignores `language` rows inside a backup file), so restoring never switches the phone's language.
- `More → Language` opens a dialog showing `English` and `ગુજરાતી` in their own scripts.
- All UI strings, date pickers, and dialog buttons use `app_en.arb` and `app_gu.arb`; digits stay Latin (0-9) and amounts keep `₹`. `Dates.display` formats dates in the active locale while `Dates.toDb/fromDb` remain `yyyy-MM-dd`.
- Theme uses `fontFamilyFallback: ['NotoSansGujarati']` with `NotoSansGujarati` Regular/Bold declared in `pubspec.yaml`.
- PDFs (lot bill, day slip, helper slip): strings containing Gujarati (U+0A80–U+0AFF) are shaped by Flutter's `TextPainter` (HarfBuzz) with `NotoSansGujarati` + `Roboto` fallback and embedded as 3x-density PNGs via a two-pass `ShapedTextCache` in `lib/pdf/shaped_text.dart`, while pure Latin/number strings stay selectable PDF text.

## Phase 9 notes (Supabase online backup)
- Implemented via plain REST (`package:http`) in `lib/data/supabase_backup_service.dart` and `lib/state/online_backup_store.dart`, with `android.permission.INTERNET` in `AndroidManifest.xml`.
- Config (`supabase_url`, `supabase_anon_key`, `supabase_email`), `supabase_refresh_token`, and `last_online_backup` live in `settings` and are excluded from `BackupService.export()` and `BackupService.restore()` so secrets never travel in backups and restores never overwrite phone credentials.
- Password is used only for `POST /auth/v1/token?grant_type=password` and never stored; access token stays in memory; rotating refresh tokens are persisted on every refresh (including automatic 401 retry).
- Upload writes both `latest.json` and `Gayatri-Handicraft-backup-YYYY-MM-DD.json` to the private `backups` bucket, records `last_online_backup` only after both succeed, and best-effort prunes dated copies older than 14 without deleting `latest.json`.
- Restore downloads, inspects, and reuses the shared `confirmRestoreDialog` (`lib/ui/backup/restore_dialog.dart`) with `BackupService.restore`.
- Home backup reminder treats the newer of `last_backup` and `last_online_backup` as the last backup date.
