import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../core/api_client.dart';
import '../core/api_response.dart';
import '../models/document.dart';

class DocumentService {
  final ApiClient api;
  DocumentService(this.api);

  Future<DocumentList> list({String view = 'active'}) async =>
      DocumentList.fromJson((await api.get('documents.php', query: {'view': view})).map);

  Future<Saved<AppDocument>> upload({
    required String name,
    required String filePath,
    String? fileName,
    String? expiryDate,
  }) async {
    final form = FormData.fromMap({
      'document_name': name,
      if (expiryDate != null && expiryDate.isNotEmpty) 'expiry_date': expiryDate,
      'file': await MultipartFile.fromFile(filePath,
          filename: fileName ?? filePath.split(RegExp(r'[\\/]')).last),
    });
    final r = await api.postForm('documents.php', form);
    return Saved(AppDocument.fromJson(J.map(r.map['document'])), r.message);
  }

  Future<String> delete(int id) async =>
      (await api.delete('documents.php', query: {'id': id})).message;

  Future<String> restore(int id) async =>
      (await api.post('document_restore.php', data: {'id': id})).message;

  /// Downloads the file (Bearer header included) into the temp folder and
  /// returns the local path.
  Future<String> download(AppDocument doc) async {
    final dir = await getTemporaryDirectory();
    final safe = doc.documentName.replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_');
    final path = '${dir.path}${Platform.pathSeparator}doc_${doc.id}_$safe.${doc.extension}';
    await api.download('document_file.php', path, query: {'id': doc.id, 'download': 1});
    return path;
  }
}
