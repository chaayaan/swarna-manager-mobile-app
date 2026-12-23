import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/meta.dart';
import '../../providers/document_provider.dart';
import '../../providers/meta_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/snack.dart';

Future<void> showUploadDocumentSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _UploadSheet(),
  );
}

class _UploadSheet extends StatefulWidget {
  const _UploadSheet();

  @override
  State<_UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState extends State<_UploadSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  DateTime? _expiry;
  String? _path;
  String? _fileName;
  int _size = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final limits = context.read<MetaProvider>().meta.uploads;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: limits.documentTypes,
      );
      if (file == null || !mounted) return;
      final path = file.path;
      if (path == null) {
        showError(context, 'Could not read the selected file');
        return;
      }
      final size = await File(path).length();
      if (!mounted) return;
      if (size > limits.documentMax) {
        showError(context, 'File is too large (max ${UploadLimits.sizeText(limits.documentMax)})');
        return;
      }
      setState(() {
        _path = path;
        _fileName = file.name;
        _size = size;
        if (_name.text.trim().isEmpty) {
          final dot = file.name.lastIndexOf('.');
          _name.text = dot > 0 ? file.name.substring(0, dot) : file.name;
        }
      });
    } catch (e) {
      if (mounted) showError(context, 'Could not pick file: $e');
    }
  }

  Future<void> _upload() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    if (_path == null) {
      showError(context, 'Choose a file to upload');
      return;
    }
    final nav = Navigator.of(context);
    try {
      final msg = await context.read<DocumentProvider>().upload(
            name: _name.text.trim(),
            filePath: _path!,
            fileName: _fileName,
            expiryDate: _expiry == null ? null : Fmt.apiDate(_expiry!),
          );
      if (!mounted) return;
      showSuccess(context, msg);
      nav.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uploading = context.watch<DocumentProvider>().uploading;
    final limits = context.watch<MetaProvider>().meta.uploads;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Upload document', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              '${limits.documentTypes.where((e) => e != 'jpeg').map((e) => e.toUpperCase()).join(', ')} · max ${UploadLimits.sizeText(limits.documentMax)}',
              style: t.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: uploading ? null : _pick,
              icon: const Icon(Icons.attach_file),
              label: Text(_fileName == null
                  ? 'Choose file'
                  : '$_fileName (${UploadLimits.sizeText(_size)})',
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Document name *', prefixIcon: Icon(Icons.description_outlined)),
              validator: (v) => requiredValidator(v, 'Document name'),
            ),
            const SizedBox(height: 12),
            DateField(
              label: 'Expiry date (optional)',
              value: _expiry,
              clearable: true,
              onChanged: (d) => setState(() => _expiry = d),
            ),
            const SizedBox(height: 20),
            BusyButton(label: 'Upload', busy: uploading, onPressed: _upload, icon: Icons.cloud_upload_outlined),
          ],
        ),
      ),
    );
  }
}
