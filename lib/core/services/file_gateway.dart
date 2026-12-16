import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../sync/cloud_store.dart';

/// Platform file operations (share, save, pick) behind an interface so that
/// cubits stay testable and widgets never touch the file system directly.
abstract class FileGateway {
  /// Opens the share sheet with the file. Returns false if it could not.
  Future<bool> share(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'});

  /// Lets the user save the file to a location of their choice.
  Future<bool> saveAs(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'});

  /// Lets the user pick a file and returns its bytes, or null if cancelled.
  Future<Uint8List?> pick({List<String> extensions = const []});
}

class PlatformFileGateway implements FileGateway {
  PlatformFileGateway({this._cloud});

  /// On the web app hosted as a Claude artifact, files are offered as downloads.
  final CloudStore? Function()? _cloud;

  CloudStore? get _downloader {
    final store = _cloud?.call();
    return store != null && store.canDownload ? store : null;
  }

  @override
  Future<bool> share(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'}) async {
    final downloader = _downloader;
    if (downloader != null) return downloader.download(bytes, fileName, mimeType);
    if (kIsWeb) return saveAs(bytes, fileName, mimeType: mimeType); // browsers: a plain download
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
        fileNameOverrides: [fileName],
        subject: fileName,
      ),
    );
    return result.status != ShareResultStatus.unavailable;
  }

  @override
  Future<bool> saveAs(Uint8List bytes, String fileName, {String mimeType = 'application/octet-stream'}) async {
    final downloader = _downloader;
    if (downloader != null) return downloader.download(bytes, fileName, mimeType);
    final uri = await FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType);
    return uri != null;
  }

  @override
  Future<Uint8List?> pick({List<String> extensions = const []}) async {
    final file = await FilePicker.pickFile(
      type: extensions.isEmpty ? FileType.any : FileType.custom,
      allowedExtensions: extensions.isEmpty ? null : extensions,
    );
    return file?.readAsBytes();
  }
}
