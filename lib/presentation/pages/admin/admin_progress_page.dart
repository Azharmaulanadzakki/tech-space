import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/export/grade_export_files.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/admin_entities.dart';
import '../../../domain/usecases/admin/export_grades_usecase.dart';
import '../../../injection_container.dart';
import '../../blocs/admin/admin_status.dart';
import '../../blocs/admin/class_overview_cubit.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/state_views.dart';
import '../student/widgets/stat_card.dart';

/// Tab Progress admin: statistik kelas dan per course.
class AdminProgressPage extends StatelessWidget {
  const AdminProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: BlocBuilder<ClassOverviewCubit, ClassOverviewState>(
        builder: (context, state) {
          final overview = state.overview;

          if (overview == null) {
            if (state.status == AdminLoadStatus.failure) {
              return ErrorView(
                message: state.error ?? 'Gagal memuat progress kelas.',
                onRetry: () => context.read<ClassOverviewCubit>().load(),
              );
            }
            return const LoadingView();
          }

          return RefreshIndicator(
            onRefresh: () => context.read<ClassOverviewCubit>().load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Progress Kelas',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _ClassCard(
                  percent: overview.averagePercent,
                  studentCount: overview.studentCount,
                ),
                const SizedBox(height: 16),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.quiz_outlined,
                          label: 'Rata-rata pre-test',
                          value: scoreText(overview.averagePre),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.fact_check_outlined,
                          label: 'Rata-rata post-test',
                          value: scoreText(overview.averagePost),
                        ),
                      ),
                      // const SizedBox(width: 12),
                      // Expanded(
                      //   child: StatCard(
                      //     icon: Icons.trending_up,
                      //     label: 'Rata-rata peningkatan',
                      //     value: deltaText(overview.averageImprovement),
                      //   ),
                      // ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => _ExportSheet(overview: overview),
                  ),
                  icon: const Icon(Icons.file_download_outlined),
                  label: const Text('Export Nilai (Excel/PDF)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => context.push('/admin/weights').then((_) {
                    if (context.mounted) {
                      context.read<ClassOverviewCubit>().load();
                    }
                  }),
                  icon: const Icon(Icons.tune),
                  label: const Text('Atur Bobot Progress'),
                ),
                const SizedBox(height: 24),
                Text(
                  'Statistik per Course',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (overview.courseStats.isEmpty)
                  Text(
                    'Belum ada course yang dipublikasikan.',
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  for (final stats in overview.courseStats) ...[
                    _CourseStatsTile(stats: stats),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.percent, required this.studentCount});

  final double percent;
  final int studentCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: (percent / 100).clamp(0.0, 1.0),
                    strokeWidth: 8,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${percent.round()}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rata-rata Progress Kelas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'dari $studentCount siswa',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseStatsTile extends StatelessWidget {
  const _CourseStatsTile({required this.stats});

  final CourseStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            stats.course.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (stats.averagePercent / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${stats.averagePercent.round()}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Mulai ${stats.startedCount} · Selesai ${stats.completedCount} '
            'dari ${stats.studentCount} siswa',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Mini(label: 'Pre-test', value: scoreText(stats.averagePre)),
              _Mini(label: 'Post-test', value: scoreText(stats.averagePost)),
              _Mini(
                label: 'Peningkatan',
                value: deltaText(stats.averageImprovement),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.overview});

  final ClassOverview overview;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  static const _all = '_all';

  String _courseId = _all;
  bool _pdf = false;
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final courseId = _courseId == _all ? null : _courseId;
      String? courseTitle;
      if (courseId != null) {
        for (final stats in widget.overview.courseStats) {
          if (stats.course.id == courseId) {
            courseTitle = stats.course.title;
            break;
          }
        }
      }

      final data = sl<BuildGradeExportUseCase>()(
        widget.overview,
        courseId: courseId,
        courseTitle: courseTitle,
      );
      final bytes = _pdf ? await buildGradePdf(data) : buildGradeExcel(data);
      await shareGradeFile(
        bytes: bytes,
        fileName: '${data.fileNameBase}.${_pdf ? 'pdf' : 'xlsx'}',
        mimeType: _pdf ? 'application/pdf' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        subject: data.title,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          'File ${_pdf ? 'PDF' : 'Excel'} siap dibagikan.',
        );
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal membuat file export.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Export Nilai',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih course atau gabungkan semua course, lalu pilih format file.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _courseId,
            decoration: const InputDecoration(
              labelText: 'Data yang diexport',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: _all, child: Text('Semua Course')),
              for (final stats in widget.overview.courseStats)
                DropdownMenuItem(
                  value: stats.course.id,
                  child: Text(
                    stats.course.title,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _courseId = value ?? _all),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Excel (.xlsx)'),
                icon: Icon(Icons.table_chart_outlined),
              ),
              ButtonSegment(
                value: true,
                label: Text('PDF'),
                icon: Icon(Icons.picture_as_pdf_outlined),
              ),
            ],
            selected: {_pdf},
            onSelectionChanged: _busy
                ? null
                : (value) => setState(() => _pdf = value.first),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: _busy ? null : _export,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
            label: Text(_busy ? 'Menyiapkan file...' : 'Export & Bagikan'),
          ),
          const SizedBox(height: 6),
          Text(
            'File akan dibuka melalui menu berbagi perangkat.',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
