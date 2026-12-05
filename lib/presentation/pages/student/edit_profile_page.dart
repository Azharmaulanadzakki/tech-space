import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/usecases/auth/auth_usecases.dart';
import '../../../injection_container.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../widgets/app_snackbar.dart';

/// Halaman edit nama dan foto profil siswa.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _photoUrl;

  bool _uploading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthBloc>().state.user;
    _name = TextEditingController(text: user?.name ?? '');
    _photoUrl = user?.photoUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    XFile? picked;
    try {
      picked = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Gambar',
            extensions: ['png', 'jpg', 'jpeg', 'webp'],
            mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
          ),
        ],
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          context.tr('Tidak bisa membuka pemilih file.'),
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
          context.tr('File tidak bisa dibaca. Coba file lain.'),
          isError: true,
        );
      }
      return;
    }

    if (!mounted) return;
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    setState(() => _uploading = true);
    try {
      final url = await sl<UploadProfilePhotoUseCase>()(
        bytes: bytes,
        fileName: file.name,
        uid: user.uid,
      );
      if (!mounted) return;
      setState(() => _photoUrl = url);
      showAppSnackBar(
        context,
        context.tr('Foto diunggah. Tekan Simpan untuk menerapkan.'),
      );
    } on Failure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          context.tr('Unggah foto gagal. Coba lagi.'),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    context.read<AuthBloc>().add(
      AuthProfileUpdateRequested(
        name: _name.text,
        photoUrl: _photoUrl.isEmpty ? null : _photoUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final currentName = _name.text.trim().isNotEmpty
        ? _name.text.trim()
        : (user?.name ?? '');
    final initial = currentName.isEmpty ? '?' : currentName[0].toUpperCase();

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) =>
          prev.info != curr.info || prev.error != curr.error,
      listener: (context, state) {
        if (!_saving) return;
        if (state.info != null) {
          if (mounted) {
            setState(() => _saving = false);
            Navigator.of(context).pop();
          }
        } else if (state.error != null) {
          if (mounted) {
            setState(() => _saving = false);
            showAppSnackBar(context, state.error!, isError: true);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('Edit Profil'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: ClipOval(
                        child: _photoUrl.isEmpty
                            ? ColoredBox(
                                color: theme.colorScheme.primaryContainer,
                                child: Center(
                                  child: Text(
                                    initial,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onPrimaryContainer,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: _photoUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => ColoredBox(
                                  color: theme.colorScheme.primaryContainer,
                                  child: Center(
                                    child: Text(
                                      initial,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onPrimaryContainer,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) =>
                                    ColoredBox(
                                      color: theme.colorScheme.primaryContainer,
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: theme.textTheme.headlineMedium
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onPrimaryContainer,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ),
                                    ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _uploading || _saving ? null : _pickPhoto,
                      icon: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        _uploading
                            ? context.tr('Mengunggah...')
                            : context.tr('Ganti foto'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: context.tr('Nama lengkap'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? context.tr('Nama wajib diisi.')
                      : null,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: user?.email ?? '',
                readOnly: true,
                decoration: InputDecoration(
                  labelText: context.tr('Email'),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saving || _uploading ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.tr('Simpan perubahan')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
