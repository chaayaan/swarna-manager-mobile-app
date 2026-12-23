import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';

import '../core/api_exception.dart';
import '../models/document.dart';
import '../services/document_service.dart';
import 'paged_provider.dart';

class DocumentProvider extends ChangeNotifier with Resettable {
  final DocumentService _service;
  DocumentProvider(this._service);

  DocumentList active = const DocumentList();
  DocumentList trash = const DocumentList(view: 'trash');
  bool loadingActive = false;
  bool loadingTrash = false;
  bool activeLoaded = false;
  bool trashLoaded = false;
  ApiException? activeError;
  ApiException? trashError;
  bool uploading = false;

  /// Id of the document currently being downloaded / opened.
  int? openingId;

  int get trashCount => activeLoaded ? active.trashCount : trash.items.length;
  int get trashDays => active.trashDays;

  Future<void> loadActive() async {
    loadingActive = true;
    notifyListeners();
    try {
      active = await _service.list(view: 'active');
      activeLoaded = true;
      activeError = null;
    } on ApiException catch (e) {
      activeError = e;
    } finally {
      loadingActive = false;
      notifyListeners();
    }
  }

  Future<void> loadTrash() async {
    loadingTrash = true;
    notifyListeners();
    try {
      trash = await _service.list(view: 'trash');
      trashLoaded = true;
      trashError = null;
    } on ApiException catch (e) {
      trashError = e;
    } finally {
      loadingTrash = false;
      notifyListeners();
    }
  }

  Future<String> upload({
    required String name,
    required String filePath,
    String? fileName,
    String? expiryDate,
  }) async {
    uploading = true;
    notifyListeners();
    try {
      final r = await _service.upload(
          name: name, filePath: filePath, fileName: fileName, expiryDate: expiryDate);
      await loadActive();
      return r.message;
    } finally {
      uploading = false;
      notifyListeners();
    }
  }

  Future<String> delete(int id) async {
    final msg = await _service.delete(id);
    active = DocumentList(
      view: active.view,
      trashCount: active.trashCount + 1,
      trashDays: active.trashDays,
      items: active.items.where((d) => d.id != id).toList(),
    );
    notifyListeners();
    loadActive();
    if (trashLoaded) loadTrash();
    return msg;
  }

  Future<String> restore(int id) async {
    final msg = await _service.restore(id);
    trash = DocumentList(
      view: trash.view,
      trashCount: trash.trashCount,
      trashDays: trash.trashDays,
      items: trash.items.where((d) => d.id != id).toList(),
    );
    notifyListeners();
    loadTrash();
    loadActive();
    return msg;
  }

  /// Downloads the file with the Bearer header and opens it with the
  /// system viewer. Returns an error text, or null on success.
  Future<String?> open(AppDocument doc) async {
    openingId = doc.id;
    notifyListeners();
    try {
      final path = await _service.download(doc);
      final res = await OpenFilex.open(path, type: doc.mimeType);
      if (res.type != ResultType.done) {
        return res.message.isEmpty ? 'No app found to open this file' : res.message;
      }
      return null;
    } on ApiException catch (e) {
      return e.fullMessage;
    } finally {
      openingId = null;
      notifyListeners();
    }
  }

  @override
  void reset() {
    active = const DocumentList();
    trash = const DocumentList(view: 'trash');
    activeLoaded = false;
    trashLoaded = false;
    activeError = null;
    trashError = null;
    notifyListeners();
  }
}
