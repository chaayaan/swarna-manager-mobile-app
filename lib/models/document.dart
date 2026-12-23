import '../core/api_response.dart';

class AppDocument {
  final int id;
  final String documentName;
  final String originalName;
  final String? mimeType;
  final String fileType;
  final bool isImage;
  final int fileSize;
  final String fileSizeText;
  final String? expiryDate;
  final int? daysToExpiry;
  final bool isExpired;
  final String? deletedAt;
  final String? purgeAt;
  final String? fileUrl;
  final String? downloadUrl;
  final String? createdAt;

  const AppDocument({
    required this.id,
    required this.documentName,
    this.originalName = '',
    this.mimeType,
    this.fileType = '',
    this.isImage = false,
    this.fileSize = 0,
    this.fileSizeText = '',
    this.expiryDate,
    this.daysToExpiry,
    this.isExpired = false,
    this.deletedAt,
    this.purgeAt,
    this.fileUrl,
    this.downloadUrl,
    this.createdAt,
  });

  factory AppDocument.fromJson(Map<String, dynamic> m) => AppDocument(
        id: J.integer(m['id']),
        documentName: J.str(m['document_name']),
        originalName: J.str(m['original_name']),
        mimeType: J.strOrNull(m['mime_type']),
        fileType: J.str(m['file_type']),
        isImage: J.boolean(m['is_image']),
        fileSize: J.integer(m['file_size']),
        fileSizeText: J.str(m['file_size_text']),
        expiryDate: J.strOrNull(m['expiry_date']),
        daysToExpiry: J.intOrNull(m['days_to_expiry']),
        isExpired: J.boolean(m['is_expired']),
        deletedAt: J.strOrNull(m['deleted_at']),
        purgeAt: J.strOrNull(m['purge_at']),
        fileUrl: J.strOrNull(m['file_url']),
        downloadUrl: J.strOrNull(m['download_url']),
        createdAt: J.strOrNull(m['created_at']),
      );

  /// Expiring within 30 days (and not yet expired).
  bool get isExpiringSoon =>
      !isExpired && daysToExpiry != null && daysToExpiry! >= 0 && daysToExpiry! <= 30;

  /// File extension used for the temp file name.
  String get extension {
    final dot = originalName.lastIndexOf('.');
    if (dot >= 0 && dot < originalName.length - 1) {
      return originalName.substring(dot + 1).toLowerCase();
    }
    if (fileType.isNotEmpty) return fileType.toLowerCase();
    return 'bin';
  }
}

/// Response of `GET documents.php`.
class DocumentList {
  final String view;
  final int trashCount;
  final int trashDays;
  final List<AppDocument> items;

  const DocumentList({
    this.view = 'active',
    this.trashCount = 0,
    this.trashDays = 30,
    this.items = const [],
  });

  factory DocumentList.fromJson(Map<String, dynamic> m) => DocumentList(
        view: J.str(m['view'], 'active'),
        trashCount: J.integer(m['trash_count']),
        trashDays: J.integer(m['trash_days'], 30),
        items: J.listOf(m['items'], AppDocument.fromJson),
      );
}
