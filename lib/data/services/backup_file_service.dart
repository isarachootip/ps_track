import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BackupFileService {
  const BackupFileService();

  Future<String> exportJsonFile(String jsonContent) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final filePath = p.join(dir.path, 'ps_track_backup_$stamp.json');
    final file = File(filePath);
    await file.writeAsString(jsonContent);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'application/json')],
        subject: 'PS Track Backup ($stamp)',
      ),
    );
    return filePath;
  }

  Future<String?> pickAndReadJsonFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return null;
    final path = files.first.path;
    if (path == null) return null;
    return File(path).readAsString();
  }
}
