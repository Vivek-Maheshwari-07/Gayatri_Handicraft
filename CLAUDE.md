# CLAUDE.md

Flutter Android app for **Gayatri Handicraft** (karigar khata, lots/bills, helpers, PDFs, backup).
Start with `README.md`, then `docs/PROJECT_CONTEXT.md`, `docs/REQUIREMENTS.md`, `docs/NEXT_STEPS.md`.

## How to work here
- The user writes **Hinglish**. Answer in simple Hinglish; code, identifiers and comments in English.
- Work in **phases**. Finish a phase completely (code + tests + emulator check + notes in `docs/REQUIREMENTS.md`),
  report what was built / verified / noticed, then **ask before the next phase**. "Haan, shuru karo" means go.
- Next work: **Phase 8 (Gujarati)** and **Phase 9 (Supabase online backup)** – see `docs/NEXT_STEPS.md`.

## Rules of the code
- Money is **integer paise**. Use `Money.format / parse / toInput`. Dates are `yyyy-MM-dd` text, use `Dates.*`.
- SQL only in `lib/data/*_repository.dart` (and `backup_service.dart`, `report_repository.dart`).
- Screens use stores in `lib/state` (or a repository via Provider for read-only pages). Stores bump `version` after changes.
- Every user-visible string goes into `lib/l10n/app_en.arb` (and later `app_gu.arb`); run `flutter gen-l10n`.
- UI import: `package:material_ui/material_ui.dart`. Inside `Row`/`Wrap` give `FilledButton` `minimumSize: Size(0, 44)`.
- Never edit `AppDatabase.schemaV1` for existing installs; add `onUpgrade` steps and bump `version`.
- A karigar or helper with records cannot be deleted (mark inactive).
- Do not commit secrets (Supabase URL/key/password, keystores). Backup files must never contain them.

## Checks before saying "done"
```powershell
flutter gen-l10n
flutter analyze        # must say: No issues found
flutter test           # all green (152 tests at the end of Phase 10)
```
Then run on the emulator and look at the real screens (see gotchas in `docs/PROJECT_CONTEXT.md` section 6).

## Test patterns
- Repositories: `sqflite_common_ffi` + `inMemoryDatabasePath` (shared DB! use `singleInstance: false` for a second one).
- Widgets: view `800×2400`, DB calls in `tester.runAsync`, load stores before `pumpWidget`, no endless spinners.
- Fakes: `BackupFiles` for share / save / pick.
