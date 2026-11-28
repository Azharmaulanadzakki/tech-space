import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../domain/circuit/circuit_geometry.dart';
import '../../../../domain/circuit/circuit_models.dart';
import '../../../../domain/circuit/circuit_store.dart';
import '../../../../injection_container.dart';
import '../../../blocs/auth/auth_bloc.dart';
import '../../../blocs/circuit/circuit_editor_cubit.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/state_views.dart';
import 'circuit_canvas.dart';
import 'circuit_panels.dart';

class CircuitEditorPage extends StatelessWidget {
  const CircuitEditorPage({super.key, required this.docId});

  final String docId;

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthBloc>().state.user?.uid ?? '';

    return BlocProvider(
      create: (_) => CircuitEditorCubit(
        store: sl<CircuitStore>(),
        userId: uid,
        docId: docId,
      )..load(),
      child: const _EditorView(),
    );
  }
}

class _EditorView extends StatefulWidget {
  const _EditorView();

  @override
  State<_EditorView> createState() => _EditorViewState();
}

class _EditorViewState extends State<_EditorView> {
  final CircuitViewport _viewport = CircuitViewport();

  Future<void> _rename(BuildContext context, String current) async {
    final cubit = context.read<CircuitEditorCubit>();
    final controller = TextEditingController(text: current);

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Ganti nama proyek')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(ctx.tr('Simpan')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) cubit.rename(name);
  }

  void _onTap(CircuitEditorCubit cubit, CircuitHit hit) {
    switch (hit) {
      case HitPin():
        cubit.tapPin(hit.pin);
      case HitPart():
        cubit.tapPart(hit.partId);
      case HitWire():
        cubit.tapWire(hit.wireId);
      case HitNothing():
        cubit.clearSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CircuitEditorCubit, CircuitEditorState>(
      listenWhen: (prev, curr) => curr.notice != null || curr.error != null,
      listener: (context, state) {
        final message = state.notice ?? state.error;
        if (message != null) {
          showAppSnackBar(
            context,
            message,
            isError: state.noticeIsError || state.error != null,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<CircuitEditorCubit>();
        final doc = state.doc;

        if (doc == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Circuit Designer')),
            body: state.status == EditorStatus.failure
                ? ErrorView(
                    message: state.error ?? context.tr('Gagal membuka proyek.'),
                    onRetry: cubit.load,
                  )
                : const LoadingView(),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doc.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  state.saved
                      ? context.tr('Tersimpan')
                      : context.tr('Menyimpan...'),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: context.tr('Urungkan'),
                icon: const Icon(Icons.undo),
                onPressed: state.canUndo && !state.simulating
                    ? cubit.undo
                    : null,
              ),
              IconButton(
                tooltip: context.tr('Ulangi'),
                icon: const Icon(Icons.redo),
                onPressed: state.canRedo && !state.simulating
                    ? cubit.redo
                    : null,
              ),
              IconButton(
                tooltip: state.simulating
                    ? context.tr('Hentikan simulasi')
                    : context.tr('Mulai simulasi'),
                icon: Icon(
                  state.simulating ? Icons.stop_circle : Icons.play_circle,
                  color: state.simulating
                      ? Colors.red.shade700
                      : Colors.green.shade700,
                  size: 30,
                ),
                onPressed: () => cubit.setSimulating(!state.simulating),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'rename':
                      _rename(context, doc.name);
                    case 'fit':
                      setState(() => _viewport.fit(doc));
                    case 'board':
                      cubit.setBoard(
                        doc.board == BoardKind.breadboard
                            ? BoardKind.plain
                            : BoardKind.breadboard,
                      );
                    case 'save':
                      cubit.saveNow();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text(context.tr('Ganti nama')),
                  ),
                  PopupMenuItem(
                    value: 'fit',
                    child: Text(context.tr('Pas ke layar')),
                  ),
                  PopupMenuItem(
                    value: 'board',
                    child: Text(
                      doc.board == BoardKind.breadboard
                          ? context.tr('Sembunyikan breadboard')
                          : context.tr('Tampilkan breadboard'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'save',
                    child: Text(context.tr('Simpan sekarang')),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              if (state.pendingPin != null)
                Container(
                  width: double.infinity,
                  color: Colors.orange.withAlpha(40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    context.tr('Ketuk pin tujuan untuk menyambungkan kabel.'),
                  ),
                ),
              Expanded(
                child: ClipRect(
                  child: CircuitCanvas(
                    viewport: _viewport,
                    doc: doc,
                    solution: state.solution,
                    selectedPartId: state.selectedPartId,
                    selectedWireId: state.selectedWireId,
                    pendingPin: state.pendingPin,
                    simulating: state.simulating,
                    gpio: state.gpio,
                    onTap: (hit) => _onTap(cubit, hit),
                    onDragStart: cubit.beginDrag,
                    onDragPart: cubit.dragPart,
                    onDragEnd: cubit.endDrag,
                  ),
                ),
              ),
              CircuitBottomPanel(
                state: state,
                onAddPart: (kind) {
                  final c = _viewport.centerWorld;
                  cubit.addPart(kind, c.dx, c.dy);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
