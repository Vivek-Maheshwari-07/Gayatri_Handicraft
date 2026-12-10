# What is left

State of the working tree when this was written: Phase 13 is complete and green (162 tests, analyzer clean).
All planned feature phases (1–13) are done; only the remaining checklist items are left.

---

## After Phase 12 (release checklist)
- [ ] Real logo (`assets/logo.png`) and shop address.
- [x] App icon and launcher name "Gayatri Handicraft".
- [x] Release build: `flutter build apk --release` (or an app bundle), create a keystore, keep it safe and **out of git**.
- [ ] Install on the owner's phone, enter real data, make the first backup.

---

## How to build and install the release APK

### 1. Create the upload/release keystore (once, outside git)
Run `keytool` (from the JDK) and store the `.jks` file outside the repository (or in a gitignored location), then back it up in at least two safe places:
```powershell
keytool -genkey -v -keystore C:\path\to\gayatri-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias gayatri
```
**Warning:** Keep the keystore file and both passwords backed up safely. If you lose the keystore or password, you **cannot** install future app updates over the existing app on the phone (Android will reject the different signature, requiring an uninstall first).

### 2. Create `android/key.properties` (gitignored)
Create `android/key.properties` with your keystore path and passwords (never commit this file):
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=gayatri
storeFile=C:\\path\\to\\gayatri-release.jks
```

### 3. Build the release APK
- First install uses `version: 0.1.0+1` in `pubspec.yaml`. For every future update, **raise the `+N` build number** (e.g. `0.1.1+2`, `0.2.0+3`) so Android accepts the update.
- Run:
```powershell
flutter build apk --release
```
- The single fat APK to copy and install on any Android phone is:
  `build/app/outputs/flutter-apk/app-release.apk`
- (Optional) Per-ABI smaller APKs can be built with `flutter build apk --release --split-per-abi`.

### 4. Install on the owner's phone
1. Copy `app-release.apk` to the phone (USB cable, WhatsApp Document, or Google Drive).
2. Tap the `.apk` file on the phone to open the package installer.
3. If Android asks, enable **"Allow from this source"** ("Install unknown apps") for your file manager/browser, then tap **Install**.

## How to replace the icon with the real logo
1. Replace `assets/logo.png` with the real 512×512 (or 1024×1024) PNG logo.
2. Update `tools/generate_icons.py` to resize the real logo into `mipmap-*/ic_launcher_foreground.png`, `mipmap-*/ic_launcher.png`, `mipmap-*/ic_launcher_monochrome.png`, and `assets/icon/app_icon_512.png` (keeping the logo inside the central 66% safe zone), then run:
   ```powershell
   python tools/generate_icons.py
   ```
