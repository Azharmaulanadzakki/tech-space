import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/circuit/circuit_models.dart';
import '../../../../domain/circuit/circuit_program.dart';
import '../../../blocs/circuit/circuit_editor_cubit.dart';

/// Membuka penyusun program blok untuk satu papan ESP32.
Future<void> showProgramEditor(BuildContext context, String partId) {
  final cubit = context.read<CircuitEditorCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _ProgramSheet(partId: partId),
    ),
  );
}

IconData blockIcon(ProgramBlock block) => switch (block) {
  SetPinBlock() => Icons.output,
  WaitBlock() => Icons.timer_outlined,
  RepeatBlock() => Icons.repeat,
  IfPinBlock() => Icons.call_split,
};

String pinLabel(int pin) => esp32PinAt(pin).label;

class _ProgramSheet extends StatelessWidget {
  const _ProgramSheet({required this.partId});

  final String partId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CircuitEditorCubit, CircuitEditorState>(
      builder: (context, state) {
        final part = state.doc?.partById(partId);
        if (part == null) return const SizedBox.shrink();
        final cubit = context.read<CircuitEditorCubit>();
        final theme = Theme.of(context);

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.memory, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('Program blok'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        context.tr('{n} blok', {'n': part.program.length}),
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'Blok dijalankan berurutan mengikuti waktu simulasi. Tekan tombol putar di halaman untuk menjalankannya.',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _BlockList(
                    blocks: part.program,
                    depth: 0,
                    onChange: (blocks) => cubit.setProgram(partId, blocks),
                  ),
                  if (part.program.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                      onPressed: () => cubit.setProgram(partId, const []),
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: Text(context.tr('Kosongkan program')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Daftar blok yang bisa disunting. Dipakai bertingkat untuk isi
/// [RepeatBlock] dan [IfPinBlock].
class _BlockList extends StatelessWidget {
  const _BlockList({
    required this.blocks,
    required this.depth,
    required this.onChange,
  });

  final List<ProgramBlock> blocks;
  final int depth;
  final ValueChanged<List<ProgramBlock>> onChange;

  bool get _canNest => depth < programMaxDepth;

  void _replace(int index, ProgramBlock block) {
    final next = [...blocks];
    next[index] = block;
    onChange(next);
  }

  void _remove(int index) {
    final next = [...blocks]..removeAt(index);
    onChange(next);
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= blocks.length) return;
    final next = [...blocks];
    final block = next.removeAt(index);
    next.insert(target, block);
    onChange(next);
  }

  Future<void> _addSetPin(BuildContext context) async {
    final block = await _askSetPin(context, null);
    if (block != null) onChange([...blocks, block]);
  }

  Future<void> _addWait(BuildContext context) async {
    final block = await _askWait(context, null);
    if (block != null) onChange([...blocks, block]);
  }

  Future<void> _addRepeat(BuildContext context) async {
    final block = await _askRepeat(context, null);
    if (block != null) onChange([...blocks, block]);
  }

  Future<void> _addIf(BuildContext context) async {
    final block = await _askIf(context, null);
    if (block != null) onChange([...blocks, block]);
  }

  Future<void> _edit(BuildContext context, int index) async {
    final block = blocks[index];
    ProgramBlock? next;
    switch (block) {
      case SetPinBlock b:
        next = await _askSetPin(context, b);
      case WaitBlock b:
        next = await _askWait(context, b);
      case RepeatBlock b:
        next = await _askRepeat(context, b);
      case IfPinBlock b:
        next = await _askIf(context, b);
    }
    if (next != null) _replace(index, next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (blocks.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD5E6DF)),
        ),
        child: Text(
          depth == 0
              ? context.tr('Belum ada blok. Tambahkan blok pertama di bawah.')
              : context.tr('Bagian ini kosong.'),
          style: theme.textTheme.bodySmall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _BlockRow(
              block: blocks[i],
              index: i,
              count: blocks.length,
              onEdit: () => _edit(context, i),
              onUp: () => _move(i, -1),
              onDown: () => _move(i, 1),
              onRemove: () => _remove(i),
            ),
          ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.output, size: 18),
              label: Text(context.tr('Atur pin')),
              onPressed: () => _addSetPin(context),
            ),
            ActionChip(
              avatar: const Icon(Icons.timer_outlined, size: 18),
              label: Text(context.tr('Tunggu')),
              onPressed: () => _addWait(context),
            ),
            if (_canNest)
              ActionChip(
                avatar: const Icon(Icons.repeat, size: 18),
                label: Text(context.tr('Pengulangan')),
                onPressed: () => _addRepeat(context),
              ),
            if (_canNest)
              ActionChip(
                avatar: const Icon(Icons.call_split, size: 18),
                label: Text(context.tr('Jika')),
                onPressed: () => _addIf(context),
              ),
          ],
        ),
      ],
    );
  }
}

class _BlockRow extends StatelessWidget {
  const _BlockRow({
    required this.block,
    required this.index,
    required this.count,
    required this.onEdit,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final ProgramBlock block;
  final int index;
  final int count;
  final VoidCallback onEdit;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nested = block is RepeatBlock || block is IfPinBlock;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: nested
              ? AppColors.primary.withAlpha(90)
              : const Color(0xFFD5E6DF),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: Text('${index + 1}', style: theme.textTheme.labelSmall),
          ),
          Icon(blockIcon(block), size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              block.label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Ubah'),
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: onEdit,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Naik'),
            icon: const Icon(Icons.arrow_upward, size: 18),
            onPressed: index == 0 ? null : onUp,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Turun'),
            icon: const Icon(Icons.arrow_downward, size: 18),
            onPressed: index == count - 1 ? null : onDown,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Hapus'),
            icon: Icon(Icons.close, size: 18, color: Colors.red.shade700),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

// ---------- dialog penyunting blok ----------

Future<SetPinBlock?> _askSetPin(
  BuildContext context,
  SetPinBlock? current,
) async {
  var pin = current?.pin ?? esp32GpioPins.first;
  var high = current?.high ?? true;

  final result = await showDialog<SetPinBlock>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(context.tr('Atur pin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Pilih pin GPIO')),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: pin,
              items: [
                for (final p in esp32GpioPins)
                  DropdownMenuItem(value: p, child: Text(pinLabel(p))),
              ],
              onChanged: (v) => setState(() => pin = v ?? pin),
            ),
            const SizedBox(height: 12),
            Text(context.tr('Keadaan')),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('HIGH')),
                ButtonSegment(value: false, label: Text('LOW')),
              ],
              selected: {high},
              onSelectionChanged: (s) => setState(() => high = s.first),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Batal')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, SetPinBlock(pin: pin, high: high)),
            child: Text(ctx.tr('Simpan')),
          ),
        ],
      ),
    ),
  );
  return result;
}

Future<WaitBlock?> _askWait(BuildContext context, WaitBlock? current) {
  return showDialog<WaitBlock>(
    context: context,
    builder: (_) => _WaitDialog(initial: current?.ms ?? 500),
  );
}

/// Dialog tunggu. Controller dimiliki State ini supaya baru dibuang setelah
/// animasi tutup selesai, bukan tepat setelah dialog ditutup.
class _WaitDialog extends StatefulWidget {
  const _WaitDialog({required this.initial});

  final int initial;

  @override
  State<_WaitDialog> createState() => _WaitDialogState();
}

class _WaitDialogState extends State<_WaitDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initial}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Tunggu')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(suffixText: 'ms'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final ms in const [100, 250, 500, 1000])
                ActionChip(
                  label: Text('$ms'),
                  onPressed: () => _controller.text = '$ms',
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Batal')),
        ),
        FilledButton(
          onPressed: () {
            final ms = int.tryParse(_controller.text.trim());
            if (ms == null) return;
            Navigator.pop(context, WaitBlock(ms: ms.clamp(0, 60000)));
          },
          child: Text(context.tr('Simpan')),
        ),
      ],
    );
  }
}

Future<RepeatBlock?> _askRepeat(
  BuildContext context,
  RepeatBlock? current,
) async {
  var times = current?.times ?? 0;
  var body = current?.body ?? const <ProgramBlock>[];

  final result = await showDialog<RepeatBlock>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(ctx.tr('Pengulangan')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(ctx.tr('Jumlah')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Slider(
                        value: times.toDouble(),
                        min: 0,
                        max: 20,
                        divisions: 20,
                        label: times == 0
                            ? ctx.tr('terus-menerus')
                            : ctx.tr('{n} kali', {'n': times}),
                        onChanged: (v) => setState(() => times = v.round()),
                      ),
                    ),
                    SizedBox(
                      width: 74,
                      child: Text(
                        times == 0
                            ? ctx.tr('selalu')
                            : ctx.tr('{n} kali', {'n': times}),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ctx.tr('Isi ulangan'),
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                _BlockList(
                  blocks: body,
                  depth: 1,
                  onChange: (v) => setState(() => body = v),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Batal')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, RepeatBlock(times: times, body: body)),
            child: Text(ctx.tr('Simpan')),
          ),
        ],
      ),
    ),
  );
  return result;
}

Future<IfPinBlock?> _askIf(BuildContext context, IfPinBlock? current) async {
  var pin = current?.pin ?? esp32GpioPins.first;
  var high = current?.high ?? true;
  var thenBody = current?.thenBody ?? const <ProgramBlock>[];
  var elseBody = current?.elseBody ?? const <ProgramBlock>[];

  final result = await showDialog<IfPinBlock>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(ctx.tr('Jika')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(ctx.tr('Pin')),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: pin,
                      items: [
                        for (final p in esp32GpioPins)
                          DropdownMenuItem(value: p, child: Text(pinLabel(p))),
                      ],
                      onChanged: (v) => setState(() => pin = v ?? pin),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<bool>(
                      value: high,
                      items: const [
                        DropdownMenuItem(value: true, child: Text('HIGH')),
                        DropdownMenuItem(value: false, child: Text('LOW')),
                      ],
                      onChanged: (v) => setState(() => high = v ?? high),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(ctx.tr('Maka'), style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 6),
                _BlockList(
                  blocks: thenBody,
                  depth: 1,
                  onChange: (v) => setState(() => thenBody = v),
                ),
                const SizedBox(height: 10),
                Text(
                  ctx.tr('Selain itu'),
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                _BlockList(
                  blocks: elseBody,
                  depth: 1,
                  onChange: (v) => setState(() => elseBody = v),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              IfPinBlock(
                pin: pin,
                high: high,
                thenBody: thenBody,
                elseBody: elseBody,
              ),
            ),
            child: Text(ctx.tr('Simpan')),
          ),
        ],
      ),
    ),
  );
  return result;
}
