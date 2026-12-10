# What is left

State of the working tree when this was written: Phase 11 is complete and green (155 tests, analyzer clean).
All planned feature phases (1–11) are done; only the release checklist remains.

---

## After Phase 11 (release checklist)
- [ ] Real logo (`assets/logo.png`) and shop address.
- [x] App icon and launcher name "Gayatri Handicraft".
- [ ] Release build: `flutter build apk --release` (or an app bundle), create a keystore, keep it safe and **out of git**.
- [ ] Install on the owner's phone, enter real data, make the first backup.

## How to replace the icon with the real logo
1. Replace `assets/logo.png` with the real 512×512 (or 1024×1024) PNG logo.
2. Update `tools/generate_icons.py` to resize the real logo into `mipmap-*/ic_launcher_foreground.png`, `mipmap-*/ic_launcher.png`, `mipmap-*/ic_launcher_monochrome.png`, and `assets/icon/app_icon_512.png` (keeping the logo inside the central 66% safe zone), then run:
   ```powershell
   python tools/generate_icons.py
   ```
