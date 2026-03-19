import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Directory> projectStorageDirectory(String projectId) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(root.path, 'projects', projectId));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

Future<Directory> projectAttachmentsDirectory(String projectId) async {
  final projectDir = await projectStorageDirectory(projectId);
  final attachmentsDir = Directory(p.join(projectDir.path, 'attachments'));
  if (!await attachmentsDir.exists()) {
    await attachmentsDir.create(recursive: true);
  }
  return attachmentsDir;
}
