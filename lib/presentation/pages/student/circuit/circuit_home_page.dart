import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../domain/circuit/circuit_models.dart';
import '../../../../domain/circuit/circuit_store.dart';
import '../../../../domain/circuit/circuit_templates.dart';
import '../../../../injection_container.dart';
import '../../../blocs/auth/auth_bloc.dart';
import '../../../blocs/circuit/circuit_home_cubit.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/state_views.dart';

class CircuitHomePage extends StatelessWidget {
  const CircuitHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthBloc>().state.user?.uid ?? '';

    return BlocProvider(
      create: (_) => CircuitHomeCubit(sl<CircuitStore>())..load(uid),
      child: _HomeView(uid: uid),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView({required this.uid});

  final String uid;

  void _open(BuildContext context, String id) {
    final cubit = context.read<CircuitHomeCubit>();
    context.push('/designer/$id').then((_) {
      if (context.mounted) cubit.load(uid);
    });
  }

  Future<void> _create(
    BuildContext context, {
    CircuitTemplate? template,
  }) async {
    final cubit = context.read<CircuitHomeCubit>();
    final id = template == null
        ? await cubit.createBlank(uid)
        : await cubit.createFromTemplate(uid, template);

    if (!context.mounted) return;
    if (id == null) {
      showAppSnackBar(
        context,
        context.tr('Gagal membuat proyek.'),
        isError: true,
      );
      return;
    }
    _open(context, id);
  }

  Future<void> _rename(BuildContext context, CircuitDoc doc) async {
    final cubit = context.read<CircuitHomeCubit>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: doc.name),
    );
    if (name != null) await cubit.rename(uid, doc, name);
  }

  Future<void> _delete(BuildContext context, CircuitDoc doc) async {
    final cubit = context.read<CircuitHomeCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Hapus proyek?')),
        content: Text(
          ctx.tr('"{nama}" akan dihapus permanen dari perangkat ini.', {
            'nama': doc.name,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('Batal')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('Hapus')),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.delete(uid, doc.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Circuit Designer')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Proyek baru')),
      ),
      body: BlocBuilder<CircuitHomeCubit, CircuitHomeState>(
        builder: (context, state) {
          if (state.status == CircuitListStatus.loading) {
            return const LoadingView();
          }
          if (state.status == CircuitListStatus.failure) {
            return ErrorView(
              message: state.error ?? context.tr('Gagal memuat proyek.'),
              onRetry: () => context.read<CircuitHomeCubit>().load(uid),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              Text(
                context.tr(
                  'Rancang dan simulasikan rangkaian listrik sederhana: baterai, resistor, LED, saklar, dan lampu.',
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              Text(
                context.tr('Proyek saya'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              if (state.projects.isEmpty)
                Text(
                  context.tr(
                    'Belum ada proyek. Tekan Proyek baru atau mulai dari contoh di bawah.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              for (final doc in state.projects)
                _Card(
                  icon: Icons.developer_board,
                  title: doc.name,
                  subtitle:
                      '${context.tr('{n} komponen · {m} kabel', {'n': doc.parts.length, 'm': doc.wires.length})}'
                      '${doc.updatedAt == null ? '' : ' · ${formatDateTime(doc.updatedAt!)}'}',
                  onTap: () => _open(context, doc.id),
                  menu: PopupMenuButton<String>(
                    onSelected: (v) => v == 'rename'
                        ? _rename(context, doc)
                        : _delete(context, doc),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(context.tr('Ganti nama')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.tr('Hapus')),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              Text(
                context.tr('Contoh rangkaian'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              for (final t in circuitTemplates)
                _Card(
                  icon: Icons.school_outlined,
                  title: context.tr(t.title),
                  subtitle: context.tr(t.description),
                  onTap: () => _create(context, template: t),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Dialog ganti nama. Controller dimiliki State ini supaya dibuang setelah
/// animasi tutup selesai, bukan tepat setelah dialog ditutup.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Ganti nama proyek')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Batal')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(context.tr('Simpan')),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.menu,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5E6DF)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withAlpha(25),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                ?menu,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
