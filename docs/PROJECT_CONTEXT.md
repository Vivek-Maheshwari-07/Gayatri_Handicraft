# Project context (hand-over)

This file is the memory of the long chat in which the app was built. Read it before changing anything.
It is written so that a new developer, or a new AI assistant session, can continue without asking the
same questions again. Business rules are in [REQUIREMENTS.md](REQUIREMENTS.md); the work that is left is in
[NEXT_STEPS.md](NEXT_STEPS.md).

## 1. Who and what

- A developer friend (writes **Hinglish**, calls the assistant "Bro") builds this app for a real small business:
  **Gayatri Handicraft** (shop phone 6352077465, address still to come).
- The owner gives raw material to **women karigars** who make **purses, kurtis and coat suits**.
  The owner is a single user. **No login, no PIN.** Data stays **offline on the phone**.
- Separately, **4 to 8 helpers** work in the shop / godown and are **paid per hour**.
- The app is **Android only** and is tested on the **Android emulator**.
- UI palette: **Indigo (`#2C3E7B`) and saffron (`#E38B1C`)** on a cream (`#FAF8F3`) page, keeping the three balance colours (`#B3261E` to pay, `#8A5A00` advance, `#2E7D32` settled) untouched.
- Language: **English first, then Gujarati** (all text must always go through the ARB files, never hard-coded).
- Backup plan: **first a backup file that can go to Google Drive, later Supabase** online backup.

### How we work (important)

- Work is split into **phases** (see below). After every phase the assistant reports what was built, what was
  verified and what it noticed, and **asks before starting the next phase**. The friend replies "Haan, shuru karo"
  (= yes, start) to continue. Keep that rhythm.
- Reply in simple **Hinglish** (Hindi written in English letters), short and clear. Code and comments are English.
- Every phase ends with: `flutter analyze` clean, all tests passing, and a manual check on the emulator
  (screenshots with `adb`), then a note added to `docs/REQUIREMENTS.md`.
- The friend has said the real owner's data matters: never lose or corrupt data, money maths must be exact.

## 2. Decisions that were confirmed (do not re-ask)

All of these came from the friend's answers to about 50 questions at the start.

**Karigar** – name, phone, village/area, notes; can be inactive; history always visible; one karigar can work on
purses, kurtis and coat suits.

**Items** – no fixed item master. Name typed each time + variety + size + category (Purse, Kurti, Coat suit, Other).
Rate typed per item line of a lot; the app suggests the last rate used for the same name. Unit = piece.

**Lot = the bill** – per karigar, bill number typed by hand (app suggests last + 1, owner may change; a duplicate
asks for confirmation). Many item lines, issue date, due date, optional raw-material amount (shown on the bill,
**never deducted**), notes. Late lots are marked "late" in lists (no phone notification).

**Receipts** – many per lot, one per day. Lines per item: good, repair, waste + defect reason.
Repair pieces go back to the karigar and stay pending until they return as good. Waste is not paid and raw-material
loss is **not charged**. A lot is done when nothing is pending; short delivery is never closed by hand.

**Money** – one khata per karigar. Payments any time, cash or UPI, optional link to a bill number.
Penalty / bonus typed by hand with a reason. Advances carry forward (balance can be negative).
Bill total always equals the real khata balance (previous balance = the rest of the khata).

**Bill PDF** – for the owner's own record: shop name, phone, address, logo; item lines, every receipt and payment,
deductions, previous balance, amount still due. A one-day slip also exists.
Address is entered in More → Shop details. Logo is `assets/logo.png` (temporary GH monogram; the real
Gayatri Mata picture will replace the same file).

**Helpers** – added by hand: name, phone, rate per hour. Daily hours (+ overtime at the **same rate**).
Payments and advances any time. Slip for a **date range**.

## 3. Phases and what each one delivered

| Phase | Delivered | Verified |
|-------|-----------|----------|
| 1 | Flutter project, SQLite schema v1 (all tables created at once), app shell with bottom navigation, karigar list/search/filter/form/detail | emulator |
| 2 | Lots with item lines, bill-number suggestion and duplicate warning, lot list/detail/form | emulator |
| 3 | Receipts (good/repair/waste + reason), pending calculation, late flag | emulator |
| 4 | Payments, penalty/bonus, khata page with running balance, balance chip, bill link | emulator, 60 tests |
| 5 | Bill PDF + day slip, shop details page, logo, bundled Roboto fonts | emulator, 73 tests |
| 6 | Helpers: list/form/detail, hours (one entry per helper per day, upsert), payments, slip PDF for a range, helpers-to-pay on Home | emulator, 99 tests |
| 7 | Home dashboard, reports, JSON backup / restore (+ share, save, reminder) | emulator, 121 tests |
| 8 | Gujarati UI, locale-aware dates, and shaped-text Gujarati PDFs (bill, day slip, helper slip) | emulator, 129 tests |
| 9 | Supabase online backup (REST Auth + Storage, pruning, shared restore confirmation) | emulator (real Supabase checked: sign in, back up, list) + MockClient, 150 tests |
| 10 | Paper-bill A5 PDF layout (indigo frame, 13-row grid, red bill no., signature box) + ShopDetails fields | emulator + photo check, 152 tests |
| 11 | Android launcher name (`Gayatri Handicraft`), adaptive/monochrome indigo+saffron `GH` icon, `assets/logo.png` | emulator (drawer + recents), 155 tests |
| 12 | Release signing via `android/key.properties` + R8 minify/shrink + release APK | `apksigner`, `aapt`, emulator (EN/GU), 156 tests |
| 13 | UI polish fixes: receive overflow error, editable shop name/phone, live validation, unsaved-changes guard, PDF header dedup | emulator (EN/GU + 720x1280/1.3x), 162 tests |

## 4. Money and data rules (code must keep these)

- **Paise everywhere**: integers in the database and in code. `Money.format(paise)` → "₹1,200", `Money.parse`, `Money.toInput`.
- Dates are `yyyy-MM-dd` text in SQLite; `Dates.toDb / fromDb / display / today`. Compare dates as text with `BETWEEN`.
- `earned(karigar) = Σ good_qty × rate`; `balance = earned + bonus − penalty − payments` (> 0 owe, < 0 advance).
- `pending(item) = issued − good − waste` (repair is still pending).
- **Helper pay**: `minutes = round(hours×60)` (+ overtime minutes), `earned = (minutes × rate + 30) ~/ 60`
  (nearest paisa). The rate is **copied into each day row** so a later rate change never rewrites old days.
  One row per helper per day (saving again changes it).
- A karigar / helper with records **cannot be deleted** (foreign keys `RESTRICT`); mark inactive instead.
- Schema changes later need `onUpgrade` steps; never edit `schemaV1` for existing databases.
- The `settings` table holds shop name / phone / address, `last_backup`, `language`, and Supabase online backup settings (`supabase_*`, `last_online_backup`).

## 5. Architecture in short

- `data/` repositories own **all SQL**; `state/` stores wrap them with `ChangeNotifier`; `ui/` only talks to stores
  (or to a repository through `Provider` for read-only screens like bill, slip, reports).
- Stores bump a `version` after every change; pages that cache data (karigar/helper detail, Home) reload when it changes.
  `LotStore` and `LedgerStore` call `karigarStore.load` through `onChanged` so balances stay fresh.
- `PurseManagerApp` (in `lib/main.dart`) receives every store/repository as a constructor parameter, so widget tests
  can build the app with an in-memory database and fakes. Current parameters: `karigarStore, lotStore, ledgerStore,
  billRepository, helperStore, helperRepository, reportRepository, backupStore, onlineBackupStore, localeStore`.
- Backup is a **JSON dump of every table** (`BackupService`) restored in **one transaction** inside the open database
  (so a bad file changes nothing). `BackupFiles` is an interface (share / save / pick) with a fake in tests.
  `last_backup`, `language`, and all `supabase_*` / `last_online_backup` keys are intentionally **not** inside the file.
- Reports and Home numbers come from `ReportRepository` (`dashboard()` and `period(from, to)`).

## 6. Gotchas and lessons (these cost real time)

**Flutter / UI**
- Import UI from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` (deprecation lint).
- The theme makes `FilledButton` full width. Inside a `Row`/`Wrap` use `minimumSize: Size(0, 44)`.
- `Row` with `CrossAxisAlignment.stretch` directly in a `ListView` crashes (infinite height) → wrap in `IntrinsicHeight`.
- Several `FloatingActionButton`s in one navigator need unique `heroTag`s (already done).
- A forever-spinning `CircularProgressIndicator` makes `tester.pumpAndSettle()` time out. Do not show a spinner while
  waiting for the user (e.g. behind a dialog).
- Clear old snackbars in the `initState` post-frame of forms, or "saved" covers the Save button.
- After editing ARB files run `flutter gen-l10n`.
- Removing a Dart lint: `[...rows, ?footer]` (null-aware element) is preferred over `if (footer != null) footer`.
- `pdf` package: use `PdfActionBarTheme` (not `PdfPreviewActionBarTheme`); the `pdf` package **does not shape Indic
  scripts** (see NEXT_STEPS, Phase 8).
- `file_picker` v13 uses **static** methods: `FilePicker.pickFile()`, `FilePicker.saveFile(...)` (no `.platform`).
- `sqflite`: `DatabaseException.isForeignKeyConstraintError` does not exist; check `e.toString().contains('FOREIGN KEY')`.

**Tests**
- Use `sqflite_common_ffi` with `inMemoryDatabasePath`. **That path is one shared database**: to get a second, separate
  database open it with `singleInstance: false` (see `openFresh()` in `test/report_backup_test.dart`).
- Widget tests: set a tall view (`800×2400`, `devicePixelRatio 1`), do DB work inside `tester.runAsync`, then
  `await tester.runAsync(() => Future.delayed(...))` and `pumpAndSettle`. Load stores **before** `pumpWidget`.
- Text can appear twice (chip + history line); use `findsWidgets` / `findsNWidgets` when that is expected.
- Date-dependent tests use `Dates.today()` offsets, never fixed calendar dates for "late" logic.

**Android / emulator / Windows**
- The machine used so far had Flutter at `D:\flutter`, Android SDK at `D:\Android\Sdk`, JDK 21 at
  `C:\Program Files\Microsoft\jdk-21.0.13.103-hotspot`, emulator id `emulator-5554` ("sdk gphone64 x86 64"),
  application id `com.gayatrihandicraft.purse_manager`. Adjust for another machine.
- Screenshots: `adb exec-out screencap -p > shot.png` (in Git Bash). Do **not** redirect in PowerShell (corrupt PNG).
- In Git Bash prefix `MSYS_NO_PATHCONV=1` before `adb shell ls /sdcard/...`, or the path is rewritten.
- Typing into fields: tap the field, then `adb shell input text "..."`; close the keyboard with `adb shell input keyevent 111`;
  `keyevent 4` is BACK and will pop the screen if the keyboard is closed.
- Build failed with "Could not close incremental caches" because the pub cache is on C: and the project on D:.
  Fixed with `kotlin.incremental=false` in `android/gradle.properties`.
- The emulator copy of the app contains **test data** (Meena, Ramesh, a dummy address). It is not real data.

## 7. Known small issues / ideas (not blocking)

- Nothing is compiled for release yet (no signing, no app icon, launcher name is the default). Do this before handing the
  APK to the owner.
- The logo is temporary and the shop address is a dummy on the emulator.
- Reports are on screen only (no PDF). Idea: a report PDF using the same `pdf_parts`.
- Idea: a quick "today's hours for all helpers" screen (one tap per helper).
- Several ARB keys are unused (`helpersComingSoon`, `slipEarnedHours`, …); clean up when translating.
- A few English strings assume a woman karigar ("what you owe her"). Helpers are neutral.

## 8. How to continue with an AI assistant

Start the new session in the repository folder and say, for example:

> Read README.md, CLAUDE.md and everything in docs/. Continue with Phase 8 as described in docs/NEXT_STEPS.md.
> Work in Hinglish, finish a phase completely (code, tests, emulator check, docs) and ask before the next one.

The original chat transcript is **not** stored in this repository (it may hold personal details). This document and
the others in `docs/` are the complete, curated version of it.
