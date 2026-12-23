import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/document.dart';
import '../../providers/document_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_list.dart';
import '../../widgets/snack.dart';
import 'upload_document_sheet.dart';

/// Documents with Active / Trash tabs.
class DocumentListScreen extends StatefulWidget {
  const DocumentListScreen({super.key});

  @override
  State<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends State<DocumentListScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<DocumentProvider>().loadActive());
    _tabs.addListener(() {
      if (_tabs.index == 1 && !_tabs.indexIsChanging) {
        final p = context.read<DocumentProvider>();
        if (!p.trashLoaded) p.loadTrash();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DocumentProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Active'),
            Tab(text: p.trashCount > 0 ? 'Trash (${p.trashCount})' : 'Trash'),
          ],
        ),
      ),
      floatingActionButton: _tabs.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => showUploadDocumentSheet(context),
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload'),
            )
          : null,
      body: TabBarView(
        controller: _tabs,
        children: [
          _DocList(
            items: p.active.items,
            loading: p.loadingActive && !p.activeLoaded,
            error: p.activeLoaded ? null : p.activeError,
            onRefresh: p.loadActive,
            trash: false,
            empty: EmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No documents',
              message: 'Keep trade licence, VAT, BSTI and other papers here.',
              actionLabel: 'Upload',
              onAction: () => showUploadDocumentSheet(context),
            ),
          ),
          _DocList(
            items: p.trash.items,
            loading: p.loadingTrash && !p.trashLoaded,
            error: p.trashLoaded ? null : p.trashError,
            onRefresh: p.loadTrash,
            trash: true,
            header: 'Deleted files are permanently removed after ${p.trash.trashDays} days.',
            empty: const EmptyState(icon: Icons.delete_outline, title: 'Trash is empty'),
          ),
        ],
      ),
    );
  }
}

class _DocList extends StatelessWidget {
  final List<AppDocument> items;
  final bool loading;
  final Object? error;
  final Future<void> Function() onRefresh;
  final bool trash;
  final String? header;
  final Widget empty;

  const _DocList({
    required this.items,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.trash,
    required this.empty,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingList(itemHeight: 72);
    if (error != null) return RefreshIndicator(onRefresh: onRefresh, child: ErrorView(error: error!, onRetry: onRefresh));
    if (items.isEmpty) {
      return RefreshIndicator(onRefresh: onRefresh, child: ScrollableEmpty(child: empty));
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(header!, style: const TextStyle(color: AppColors.muted)),
            ),
          for (final d in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DocTile(doc: d, trash: trash),
            ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final AppDocument doc;
  final bool trash;
  const _DocTile({required this.doc, required this.trash});

  IconData get _icon {
    if (doc.isImage) return Icons.image_outlined;
    switch (doc.extension) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Future<void> _open(BuildContext context) async {
    final err = await context.read<DocumentProvider>().open(doc);
    if (err != null && context.mounted) showError(context, err);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showConfirmDialog(context,
        title: 'Move to trash?',
        message: '"${doc.documentName}" will be moved to Trash. You can restore it later.',
        confirmText: 'Move to trash',
        destructive: true,
        icon: Icons.delete_outline);
    if (!ok || !context.mounted) return;
    try {
      final msg = await context.read<DocumentProvider>().delete(doc.id);
      if (context.mounted) showSuccess(context, msg);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _restore(BuildContext context) async {
    try {
      final msg = await context.read<DocumentProvider>().restore(doc.id);
      if (context.mounted) showSuccess(context, msg);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final opening = context.select<DocumentProvider, bool>((p) => p.openingId == doc.id);
    final color = doc.extension == 'pdf' ? AppColors.danger : (doc.isImage ? AppColors.info : AppColors.purple);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: trash || opening ? null : () => _open(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: opening
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : Icon(_icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(doc.documentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  [doc.extension.toUpperCase(), if (doc.fileSizeText.isNotEmpty) doc.fileSizeText].join(' · '),
                  style: t.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                if (trash)
                  Text('Deleted ${Fmt.date(doc.deletedAt)} · purges ${Fmt.date(doc.purgeAt)}',
                      style: t.labelSmall?.copyWith(color: AppColors.danger))
                else
                  _ExpiryBadge(doc: doc),
              ]),
            ),
            if (trash)
              TextButton.icon(
                onPressed: () => _restore(context),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Restore'),
              )
            else
              PopupMenuButton<String>(
                onSelected: (v) => v == 'open' ? _open(context) : _delete(context),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'open', child: Text('Open')),
                  PopupMenuItem(value: 'delete', child: Text('Move to trash')),
                ],
              ),
          ]),
        ),
      ),
    );
  }
}

class _ExpiryBadge extends StatelessWidget {
  final AppDocument doc;
  const _ExpiryBadge({required this.doc});

  @override
  Widget build(BuildContext context) {
    if (doc.expiryDate == null) {
      return Text('No expiry', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.muted));
    }
    Color color;
    String text;
    if (doc.isExpired) {
      color = AppColors.danger;
      text = 'Expired ${Fmt.date(doc.expiryDate)}';
    } else if (doc.isExpiringSoon) {
      color = AppColors.orange;
      final days = doc.daysToExpiry!;
      text = days == 0 ? 'Expires today' : 'Expires in $days day${days == 1 ? '' : 's'}';
    } else {
      color = AppColors.success;
      text = 'Valid till ${Fmt.date(doc.expiryDate)}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
