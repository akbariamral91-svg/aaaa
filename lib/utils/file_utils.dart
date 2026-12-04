import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Error with a user-facing Persian message.
class FileInputException implements Exception {
  final String message;
  const FileInputException(this.message);
}

class PickedTextFile {
  final String name;
  final String content;
  const PickedTextFile(this.name, this.content);
}

/// Lets the user pick a .txt file and returns its strict UTF-8 content.
Future<PickedTextFile?> pickTextFile({required int maxBytes}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['txt'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.first;
  final Uint8List? bytes = file.bytes;
  if (bytes == null) {
    throw const FileInputException('خواندن فایل ممکن نشد');
  }
  if (bytes.length > maxBytes) {
    final mb = (maxBytes / (1024 * 1024)).round();
    throw FileInputException('حجم فایل بیش از $mb مگابایت است');
  }
  String content;
  try {
    content = utf8.decode(bytes, allowMalformed: false);
  } on FormatException {
    throw const FileInputException('فایل باید متن معتبر UTF-8 باشد');
  }
  if (content.startsWith('\uFEFF')) content = content.substring(1);
  return PickedTextFile(file.name, content);
}

String timestampForFileName() {
  final n = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${two(n.month)}${two(n.day)}-${two(n.hour)}${two(n.minute)}${two(n.second)}';
}

/// Writes [content] to a temp file and returns its path.
Future<String> writeTempTextFile(String fileName, String content) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(content, flush: true);
  return file.path;
}

Future<void> shareTextFile(String path) async {
  await Share.shareXFiles([XFile(path, mimeType: 'text/plain')]);
}

Future<void> shareText(String text) async {
  await Share.share(text);
}

/// Lets the user choose where to save a copy of the file. Returns true if saved.
Future<bool> saveTextFileCopy(String fileName, String path) async {
  final bytes = await File(path).readAsBytes();
  final target = await FilePicker.platform.saveFile(
    dialogTitle: 'ذخیره فایل',
    fileName: fileName,
    bytes: bytes,
  );
  return target != null;
}
