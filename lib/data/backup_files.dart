import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Moves backup text in and out of the phone. A separate class so tests can
/// use a fake instead of the Android share sheet and file picker.
abstract class BackupFiles {
  /// Opens the share sheet. False when the user closed it without choosing.
  Future<bool> share(String fileName, String text);

  /// Lets the user choose where to save. False when cancelled.
  Future<bool> save(String fileName, String text);

  /// Lets the user choose a file; null when cancelled.
  Future<String?> pickText();
}

class DeviceBackupFiles implements BackupFiles {
  const DeviceBackupFiles();

  @override
  Future<bool> share(String fileName, String text) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(text, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(
        subject: fileName,
        files: [XFile(file.path, mimeType: 'application/json', name: fileName)],
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<bool> save(String fileName, String text) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(text)),
      mimeType: 'application/json',
    );
    return uri != null;
  }

  @override
  Future<String?> pickText() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return utf8.decode(await file.readAsBytes());
  }
}
