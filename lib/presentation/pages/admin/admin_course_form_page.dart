import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../domain/entities/course.dart';
import '../../../domain/entities/progress_weights.dart';
import '../../../domain/game/missions.dart';
import '../../../domain/usecases/admin/admin_course_usecases.dart';
import '../../../domain/usecases/admin/admin_overview_usecases.dart';
import '../../../injection_container.dart';
import '../../blocs/admin/admin_form_cubit.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/course_thumbnail.dart';
import '../../widgets/state_views.dart';
import 'admin_widgets.dart';
import 'course_weights_card.dart';

/// Data form: course yang diedit dan bobot bawaan (sebagai acuan).
typedef _CourseBundle = ({Course course, ProgressWeights global});

class AdminCourseFormPage extends StatelessWidget {
  const AdminCourseFormPage({super.key, this.courseId});

  /// Null = course baru.
  final String? courseId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminFormCubit<_CourseBundle>(
        load: () async {
          final course = await sl<GetCourseFormUseCase>()(courseId);
          final global = await sl<GetProgressWeightsUseCase>()();
          return (course: course, global: global);
        },
        save: (bundle) async {
          await sl<SaveCourseUseCase>()(bundle.course);
        },
      )..init(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(courseId == null ? 'Tambah Course' : 'Edit Course'),
        ),
        body:
            BlocConsumer<
              AdminFormCubit<_CourseBundle>,
              AdminFormState<_CourseBundle>
            >(
              listenWhen: (prev, curr) =>
                  prev.status != curr.status || curr.error != null,
              listener: (context, state) => handleAdminFormState(
                context,
                state,
                savedMessage: 'Course tersimpan.',
              ),
              builder: (context, state) {
                final initial = state.initial;

                if (initial == null) {
                  if (state.status == AdminFormStatus.failure) {
                    return ErrorView(
                      message: state.loadError ?? 'Gagal memuat data.',
                      onRetry: () =>
                          context.read<AdminFormCubit<_CourseBundle>>().init(),
                    );
                  }
                  return const LoadingView();
                }

                return _CourseForm(
                  initial: initial,
                  isSaving: state.status == AdminFormStatus.saving,
                );
              },
            ),
      ),
    );
  }
}

class _CourseForm extends StatefulWidget {
  const _CourseForm({required this.initial, required this.isSaving});

  final _CourseBundle initial;
  final bool isSaving;

  @override
  State<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<_CourseForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _thumbnail;
  late final TextEditingController _duration;
  late final TextEditingController _order;
  late final TextEditingController _objectives;
  late final TextEditingController _wPre;
  late final TextEditingController _wMaterials;
  late final TextEditingController _wGame;
  late final TextEditingController _wPost;
  late String _level;
  late bool _hasGame;
  late bool _isPublished;
  late bool _customWeights;
  late Set<String> _missionIds;
  bool _uploadingCover = false;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  @override
  void initState() {
    super.initState();
    final c = widget.initial.course;
    final start = c.weights ?? widget.initial.global;

    _title = TextEditingController(text: c.title);
    _description = TextEditingController(text: c.description);
    _thumbnail = TextEditingController(text: c.thumbnailUrl);
    _duration = TextEditingController(text: '${c.duration}');
    _order = TextEditingController(text: '${c.order}');
    _objectives = TextEditingController(text: c.objectives.join('\n'));
    _wPre = TextEditingController(text: _fmt(start.preTest));
    _wMaterials = TextEditingController(text: _fmt(start.materials));
    _wGame = TextEditingController(text: _fmt(start.game));
    _wPost = TextEditingController(text: _fmt(start.postTest));
    _level = SaveCourseUseCase.levels.contains(c.level)
        ? c.level
        : SaveCourseUseCase.levels.first;
    _hasGame = c.hasGame;
    _isPublished = c.isPublished;
    _customWeights = c.weights != null;
    _missionIds = {...c.missionIds};
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _thumbnail,
      _duration,
      _order,
      _objectives,
      _wPre,
      _wMaterials,
      _wGame,
      _wPost,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  WeightsParse _parseWeights() => ProgressWeights.fromTexts(
    preTest: _wPre.text,
    materials: _wMaterials.text,
    game: _wGame.text,
    postTest: _wPost.text,
    hasGame: _hasGame,
  );

  void _setWeightTexts(ProgressWeights w) {
    _wPre.text = _fmt(w.preTest);
    _wMaterials.text = _fmt(w.materials);
    _wGame.text = _fmt(w.game);
    _wPost.text = _fmt(w.postTest);
  }

  void _balance() {
    final parsed = _parseWeights();
    final weights = parsed.weights;
    if (weights == null) {
      showAppSnackBar(
        context,
        parsed.error ?? 'Bobot tidak valid.',
        isError: true,
      );
      return;
    }
    setState(() => _setWeightTexts(weights.balanced(hasGame: _hasGame)));
  }

  void _copyGlobal() {
    setState(() => _setWeightTexts(widget.initial.global));
  }

  Future<void> _pickCover() async {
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

    setState(() => _uploadingCover = true);
    try {
      final url = await sl<UploadCourseCoverUseCase>()(
        bytes: bytes,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() => _thumbnail.text = url);
      showAppSnackBar(
        context,
        'Sampul diunggah. Tekan Simpan untuk menerapkan.',
      );
    } on Failure catch (f) {
      if (mounted) showAppSnackBar(context, f.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Unggah gagal. Coba lagi.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    // Null berarti course memakai bobot bawaan.
    ProgressWeights? weights;
    if (_customWeights) {
      final parsed = _parseWeights();
      if (!parsed.ok) {
        showAppSnackBar(
          context,
          parsed.error ?? 'Bobot tidak valid.',
          isError: true,
        );
        return;
      }
      weights = parsed.weights;
    }

    final base = widget.initial.course;
    context.read<AdminFormCubit<_CourseBundle>>().submit((
      course: Course(
        id: base.id,
        title: _title.text,
        description: _description.text,
        thumbnailUrl: _thumbnail.text,
        level: _level,
        duration: int.parse(_duration.text.trim()),
        order: int.parse(_order.text.trim()),
        objectives: _objectives.text.split('\n'),
        hasGame: _hasGame,
        missionIds: _hasGame ? _missionIds.toList() : const [],
        weights: weights,
        isPublished: _isPublished,
      ),
      global: widget.initial.global,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                      labelText: 'Judul course',
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Judul wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                    minLines: 3,
                    maxLines: 6,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _level,
                    decoration: const InputDecoration(labelText: 'Level'),
                    items: [
                      for (final level in SaveCourseUseCase.levels)
                        DropdownMenuItem(value: level, child: Text(level)),
                    ],
                    onChanged: (value) =>
                        setState(() => _level = value ?? _level),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _duration,
                          decoration: const InputDecoration(
                            labelText: 'Durasi (menit)',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              validateInt(v, field: 'Durasi', min: 1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _order,
                          decoration: const InputDecoration(
                            labelText: 'Urutan',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              validateInt(v, field: 'Urutan', min: 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _thumbnail,
                    decoration: const InputDecoration(
                      labelText: 'URL thumbnail (opsional)',
                      helperText: 'Bisa tempel link gambar atau unggah sampul di bawah.',
                    ),
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CourseThumbnail(url: _thumbnail.text, height: 150),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: widget.isSaving || _uploadingCover
                        ? null
                        : _pickCover,
                    icon: _uploadingCover
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _uploadingCover
                          ? 'Mengunggah sampul...'
                          : 'Unggah sampul course',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _objectives,
                    decoration: const InputDecoration(
                      labelText: 'Tujuan pembelajaran',
                      helperText: 'Satu tujuan per baris',
                      alignLabelWithHint: true,
                    ),
                    minLines: 3,
                    maxLines: 8,
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Simulasi (game IoT)'),
                    subtitle: const Text(
                      'Aktifkan jika course ini punya game simulasi. Post-test baru '
                      'terbuka setelah semua misi simulasi selesai (jika bobot simulasi '
                      'lebih dari 0).',
                    ),
                    value: _hasGame,
                    onChanged: (v) => setState(() => _hasGame = v),
                  ),
                  if (_hasGame) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Misi untuk course ini',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      'Tidak ada yang dicentang berarti semua misi dipakai.',
                      style: theme.textTheme.bodySmall,
                    ),
                    for (final m in bundledMissions)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text('${m.order}. ${m.title}'),
                        subtitle: Text(
                          m.goal,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: _missionIds.contains(m.id),
                        onChanged: (checked) => setState(() {
                          if (checked == true) {
                            _missionIds.add(m.id);
                          } else {
                            _missionIds.remove(m.id);
                          }
                        }),
                      ),
                  ],
                  CourseWeightsCard(
                    custom: _customWeights,
                    onCustomChanged: (v) => setState(() => _customWeights = v),
                    global: widget.initial.global,
                    hasGame: _hasGame,
                    preCtrl: _wPre,
                    materialsCtrl: _wMaterials,
                    gameCtrl: _wGame,
                    postCtrl: _wPost,
                    parsed: _customWeights ? _parseWeights() : null,
                    onChanged: () => setState(() {}),
                    onBalance: _balance,
                    onCopyGlobal: _copyGlobal,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dipublikasikan'),
                    subtitle: const Text(
                      'Siswa hanya melihat course yang dipublikasikan.',
                    ),
                    value: _isPublished,
                    onChanged: (v) => setState(() => _isPublished = v),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: widget.isSaving || _uploadingCover
                        ? null
                        : _submit,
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
