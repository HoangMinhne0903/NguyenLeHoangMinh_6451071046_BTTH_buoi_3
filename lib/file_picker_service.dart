import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;

import 'profile_store.dart';

abstract class ResumePickerService {
  Future<ResumeFileData?> pickResumeFile();
}

class SystemResumePickerService implements ResumePickerService {
  const SystemResumePickerService();

  @override
  Future<ResumeFileData?> pickResumeFile() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.any,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.single;
    final filePath = file.path;
    final sizeBytes = file.size;
    final fileName = file.name.isNotEmpty
        ? file.name
        : filePath != null
        ? path.basename(filePath)
        : 'document';

    String? storedPath = filePath;
    if (storedPath == null && file.bytes != null) {
      final tempPath = path.join(Directory.systemTemp.path, fileName);
      await File(tempPath).writeAsBytes(file.bytes!);
      storedPath = tempPath;
    }

    return ResumeFileData(
      fileName: fileName,
      filePath: storedPath ?? '',
      sizeBytes: sizeBytes,
      addedAtIso: DateTime.now().toIso8601String(),
    );
  }
}

class MemoryResumePickerService implements ResumePickerService {
  const MemoryResumePickerService(this.file);

  final ResumeFileData? file;

  @override
  Future<ResumeFileData?> pickResumeFile() async => file;
}
