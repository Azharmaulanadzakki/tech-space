import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../core/utils/external_link.dart';
import '../../../core/utils/media_links.dart';
import '../../../core/utils/pdf_links.dart';
import '../../../domain/entities/ar_asset_kind.dart';
import '../../../domain/entities/course_material.dart';
import '../../../domain/usecases/admin/admin_material_usecases.dart';
import '../../../domain/usecases/ar/ar_upload_usecase.dart';
import '../../../injection_container.dart';
import '../../blocs/admin/admin_form_cubit.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/state_views.dart';
import 'admin_widgets.dart';

class AdminMaterialFormPage extends StatelessWidget {
  const AdminMaterialFormPage({
    super.key,
    required this.courseId,
    this.materialId,
  });

  final String courseId;

  /// Null = materi baru.
  final String? materialId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminFormCubit<CourseMaterial>(
        load: () => sl<GetMaterialFormUseCase>()(
          courseId: courseId,
          materialId: materialId,
        ),
        save: (material) async {
          await sl<SaveMaterialUseCase>()(material);
        },
      )..init(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(materialId == null ? 'Tambah Materi' : 'Edit Materi'),
        ),
        body:
            BlocConsumer<
              AdminFormCubit<CourseMaterial>,
              AdminFormState<CourseMaterial>
            >(
              listenWhen: (prev, curr) =>
                  prev.status != curr.status || curr.error != null,
              listener: (context, state) => handleAdminFormState(
                context,
                state,
                savedMessage: 'Materi tersimpan.',
              ),
              builder: (context, state) {
                final initial = state.initial;

                if (initial == null) {
                  if (state.status == AdminFormStatus.failure) {
                    return ErrorView(
                      message: state.loadError ?? 'Gagal memuat data.',
                      onRetry: () =>
                          context.read<AdminFormCubit<CourseMaterial>>().init(),
                    );
                  }
                  return const LoadingView();
                }

                return _MaterialForm(
                  initial: initial,
                  isSaving: state.status == AdminFormStatus.saving,
                );
              },
            ),
      ),
    );
  }
}

class _MaterialForm extends StatefulWidget {
  const _MaterialForm({required this.initial, required this.isSaving});

  final CourseMaterial initial;
  final bool isSaving;

  @override
  State<_MaterialForm> createState() => _MaterialFormState();
}

class _MaterialFormState extends State<_MaterialForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _content;
  late final TextEditingController _videoUrl;
  late final TextEditingController _videoDescription;
  late final TextEditingController _pdfUrl;
  late final TextEditingController _order;
  late MaterialKind _type;
  late bool _isPublished;

  bool _uploading = false;

  /// Nama dan ukuran file yang baru diunggah, untuk tampilan.
  String? _pdfNote;

  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    _title = TextEditingController(text: m.title);
    _content = TextEditingController(text: m.content);
    _videoUrl = TextEditingController(
      text: m.type == MaterialKind.video ? m.mediaUrl : '',
    );
    _videoDescription = TextEditingController(
      text: m.type == MaterialKind.video ? m.description : '',
    );
    _pdfUrl = TextEditingController(
      text: m.type == MaterialKind.pdf ? m.mediaUrl : '',
    );
    _order = TextEditingController(text: '${m.order}');
    _type = m.type;
    _isPublished = m.isPublished;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _videoUrl.dispose();
    _videoDescription.dispose();
    _pdfUrl.dispose();
    _order.dispose();
    super.dispose();
  }

  static String _typeLabel(MaterialKind type) {
    switch (type) {
      case MaterialKind.text:
        return 'Teks (bacaan)';
      case MaterialKind.video:
        return 'Video YouTube';
      case MaterialKind.pdf:
        return 'Dokumen PDF (unggah file)';
    }
  }

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(0)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  String? _validateVideo(String? value) {
    final url = (value ?? '').trim();
    if (url.isEmpty) return null;
    return extractYoutubeId(url) == null ? 'Link YouTube tidak dikenali' : null;
  }

  Future<void> _pickPdf() async {
    XFile? picked;
    try {
      picked = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'PDF',
            extensions: ['pdf'],
            mimeTypes: ['application/pdf'],
          ),
        ],
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Tidak bisa membuka pemilih file.',
          isError: true,
        );
      }
      return;
    }

    final file = picked;
    if (file == null) return;

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'File tidak bisa dibaca. Coba file lain.',
          isError: true,
        );
      }
      return;
    }

    setState(() => _uploading = true);
    try {
      final url = await sl<UploadArAssetUseCase>()(
        bytes: bytes,
        fileName: file.name,
        kind: ArAssetKind.pdf,
      );
      if (!mounted) return;
      setState(() {
        _pdfUrl.text = url;
        _pdfNote = '${file.name} · ${_size(bytes.length)}';
      });
      showAppSnackBar(context, 'PDF diunggah. Tekan Simpan untuk menerapkan.');
    } on Failure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Unggah gagal. Coba lagi.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final mediaUrl = switch (_type) {
      MaterialKind.video => _videoUrl.text,
      MaterialKind.pdf => _pdfUrl.text,
      MaterialKind.text => '',
    };

    context.read<AdminFormCubit<CourseMaterial>>().submit(
      CourseMaterial(
        id: widget.initial.id,
        courseId: widget.initial.courseId,
        title: _title.text,
        content: _type == MaterialKind.text ? _content.text : '',
        type: _type,
        mediaUrl: mediaUrl,
        order: int.parse(_order.text.trim()),
        description: _type == MaterialKind.video
            ? _videoDescription.text.trim()
            : '',
        isPublished: _isPublished,
      ),
    );
  }

  Widget _videoHint(BuildContext context) {
    final theme = Theme.of(context);
    final url = _videoUrl.text.trim();

    if (url.isEmpty) {
      return Text(
        'Unggah video ke YouTube sebagai Unlisted dan aktifkan "Allow embedding".',
        style: theme.textTheme.bodySmall,
      );
    }
    final id = extractYoutubeId(url);
    return Text(
      id == null
          ? 'Link YouTube tidak dikenali.'
          : 'Video terdeteksi (ID: $id).',
      style: theme.textTheme.bodySmall?.copyWith(
        color: id == null ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Widget _pdfSection(BuildContext context) {
    final theme = Theme.of(context);
    final url = _pdfUrl.text.trim();
    final has = url.isNotEmpty;
    final own = isOwnPdfUrl(url);
    final busy = widget.isSaving || _uploading;

    final String subtitle;
    if (!has) {
      subtitle = 'Hanya file .pdf, maksimal 10 MB.';
    } else if (own) {
      subtitle = 'Tersimpan di penyimpanan aplikasi.';
    } else {
      subtitle =
          'File lama dari link luar. Unggah file PDF untuk menggantinya.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Icon(
                has ? Icons.picture_as_pdf : Icons.upload_file_outlined,
                color: has ? Colors.red.shade700 : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      has
                          ? (_pdfNote ?? pdfFileLabel(url))
                          : 'Belum ada file PDF',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : _pickPdf,
              icon: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file),
              label: Text(
                _uploading
                    ? 'Mengunggah...'
                    : (has ? 'Ganti file PDF' : 'Unggah file PDF'),
              ),
            ),
            if (has)
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final ok = await openExternalUrl(url);
                        if (!ok && context.mounted) {
                          showAppSnackBar(
                            context,
                            'Link tidak bisa dibuka.',
                            isError: true,
                          );
                        }
                      },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Lihat'),
              ),
            if (has)
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        _pdfUrl.clear();
                        _pdfNote = null;
                      }),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus file'),
              ),
          ],
        ),
        if (has) ...[
          const SizedBox(height: 4),
          Text(
            'Perubahan baru berlaku setelah menekan Simpan.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isSaving || _uploading;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(
                      labelText: 'Judul materi',
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Judul wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<MaterialKind>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: 'Tipe materi'),
                    items: [
                      for (final type in MaterialKind.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(type)),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _type = value ?? _type),
                  ),
                  const SizedBox(height: 16),
                  if (_type == MaterialKind.text)
                    TextFormField(
                      controller: _content,
                      decoration: const InputDecoration(
                        labelText: 'Isi materi',
                        alignLabelWithHint: true,
                      ),
                      minLines: 8,
                      maxLines: 20,
                    )
                  else if (_type == MaterialKind.video) ...[
                    TextFormField(
                      controller: _videoUrl,
                      decoration: const InputDecoration(
                        labelText: 'Link YouTube',
                      ),
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setState(() {}),
                      validator: _validateVideo,
                    ),
                    const SizedBox(height: 8),
                    _videoHint(context),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _videoDescription,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi materi (opsional)',
                        helperText: 'Tuliskan poin atau hal penting yang perlu dipelajari siswa dari video ini.',
                        alignLabelWithHint: true,
                      ),
                      minLines: 3,
                      maxLines: 8,
                    ),
                  ] else
                    _pdfSection(context),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _order,
                    decoration: const InputDecoration(labelText: 'Urutan'),
                    keyboardType: TextInputType.number,
                    validator: (v) => validateInt(v, field: 'Urutan', min: 1),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dipublikasikan'),
                    subtitle: const Text(
                      'Materi draft tidak tampil untuk siswa.',
                    ),
                    value: _isPublished,
                    onChanged: (v) => setState(() => _isPublished = v),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: widget.isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
