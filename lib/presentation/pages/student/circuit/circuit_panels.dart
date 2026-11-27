import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/circuit/circuit_format.dart';
import '../../../../domain/circuit/circuit_models.dart';
import '../../../../domain/circuit/circuit_program.dart';
import '../../../../domain/circuit/circuit_solver.dart';
import '../../../blocs/circuit/circuit_editor_cubit.dart';
import 'circuit_program_panel.dart';

IconData _iconOf(PartKind kind) => switch (kind) {
  PartKind.battery => Icons.battery_full,
  PartKind.resistor => Icons.density_small,
  PartKind.led => Icons.lightbulb_outline,
  PartKind.toggleSwitch => Icons.toggle_on_outlined,
  PartKind.lamp => Icons.emoji_objects_outlined,
  PartKind.diode => Icons.arrow_right_alt,
  PartKind.potentiometer => Icons.tune,
  PartKind.capacitor => Icons.battery_charging_full,
  PartKind.esp32 => Icons.memory,
};

/// Panel di bawah kanvas: palet komponen, pengaturan komponen terpilih,
/// atau hasil simulasi.
class CircuitBottomPanel extends StatelessWidget {
  const CircuitBottomPanel({
    super.key,
    required this.state,
    required this.onAddPart,
  });

  final CircuitEditorState state;
  final ValueChanged<PartKind> onAddPart;

  @override
  Widget build(BuildContext context) {
    final Widget content;

    if (state.simulating) {
      content = _SimulationPanel(state: state);
    } else if (state.selectedPart != null) {
      content = _PartPanel(
        part: state.selectedPart!,
        solution: state.solution,
        gpio: state.gpio,
      );
    } else if (state.selectedWireId != null) {
      content = const _WirePanel();
    } else {
      content = _Palette(onAddPart: onAddPart);
    }

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 300),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFD5E6DF))),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: content,
        ),
      ),
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette({required this.onAddPart});

  final ValueChanged<PartKind> onAddPart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Tambah komponen'),
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr(
            'Ketuk satu pin lalu pin lain untuk membuat kabel. Seret komponen untuk memindahkan.',
          ),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final kind in PartKind.values)
              ActionChip(
                avatar: Icon(_iconOf(kind), size: 18),
                label: Text(context.tr(kind.label)),
                onPressed: () => onAddPart(kind),
              ),
          ],
        ),
      ],
    );
  }
}

Future<void> _askNumber(
  BuildContext context, {
  required String title,
  required String unit,
  required double current,
  required ValueChanged<double> onValue,
}) async {
  final value = await showDialog<double>(
    context: context,
    builder: (_) => _NumberDialog(title: title, unit: unit, initial: current),
  );
  if (value != null) onValue(value);
}

/// Dialog isian angka. Controller dimiliki State ini supaya baru dibuang
/// setelah animasi tutup selesai.
class _NumberDialog extends StatefulWidget {
  const _NumberDialog({
    required this.title,
    required this.unit,
    required this.initial,
  });

  final String title;
  final String unit;
  final double initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial == widget.initial.roundToDouble()
        ? widget.initial.round().toString()
        : widget.initial.toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(suffixText: widget.unit),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Batal')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            double.tryParse(_controller.text.trim().replaceAll(',', '.')),
          ),
          child: Text(context.tr('Terapkan')),
        ),
      ],
    );
  }
}

class _PartPanel extends StatelessWidget {
  const _PartPanel({
    required this.part,
    required this.solution,
    required this.gpio,
  });

  final PlacedPart part;
  final CircuitSolution? solution;
  final Map<String, GpioDrive> gpio;

  static const _resistors = [100.0, 220.0, 330.0, 470.0, 1000.0, 2200.0, 4700.0, 10000.0];
  static const _voltages = [1.5, 3.0, 5.0, 6.0, 9.0, 12.0, 24.0];
  static const _pots = [1000.0, 5000.0, 10000.0, 50000.0, 100000.0];
  static const _caps = [1.0, 10.0, 47.0, 100.0, 470.0, 1000.0];

  Widget _chips<T>(
    BuildContext context, {
    required List<double> values,
    required String Function(double) format,
    required ValueChanged<double> onPick,
    required VoidCallback onCustom,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(format(v)),
            selected: part.value == v,
            onSelected: (_) => onPick(v),
          ),
        ActionChip(
          label: Text(context.tr('Lainnya...')),
          onPressed: onCustom,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CircuitEditorCubit>();

    final Widget editor;
    switch (part.kind) {
      case PartKind.battery:
        editor = _chips<void>(
          context,
          values: _voltages,
          format: formatVolts,
          onPick: cubit.setValue,
          onCustom: () => _askNumber(
            context,
            title: context.tr('Tegangan baterai'),
            unit: 'V',
            current: part.value,
            onValue: cubit.setValue,
          ),
        );
      case PartKind.resistor:
        editor = _chips<void>(
          context,
          values: _resistors,
          format: formatOhms,
          onPick: cubit.setValue,
          onCustom: () => _askNumber(
            context,
            title: context.tr('Nilai resistor'),
            unit: 'Ω',
            current: part.value,
            onValue: cubit.setValue,
          ),
        );
      case PartKind.led:
        editor = Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in LedColor.values)
              ChoiceChip(
                avatar: CircleAvatar(backgroundColor: Color(c.argb), radius: 8),
                label: Text(c.label),
                selected: part.variant == c.index,
                onSelected: (_) => cubit.setVariant(c.index),
              ),
          ],
        );
      case PartKind.toggleSwitch:
        editor = SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 0, label: Text(context.tr('Terbuka'))),
            ButtonSegment(value: 1, label: Text(context.tr('Tertutup'))),
          ],
          selected: {part.variant == 1 ? 1 : 0},
          onSelectionChanged: (s) => cubit.setVariant(s.first),
        );
      case PartKind.lamp:
        editor = Text(
          context.tr(
            'Lampu 6 V, 0,6 W. Terang penuh pada 6 V, redup di bawahnya, dan bisa putus jika tegangan terlalu tinggi.',
          ),
          style: theme.textTheme.bodySmall,
        );
      case PartKind.diode:
        editor = Text(
          context.tr(
            'Dioda penyearah: arus hanya mengalir dari anoda ke katoda setelah tegangan maju sekitar 0,7 V. Batas aman 1 A.',
          ),
          style: theme.textTheme.bodySmall,
        );
      case PartKind.potentiometer:
        editor = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _chips<void>(
              context,
              values: _pots,
              format: formatOhms,
              onPick: cubit.setValue,
              onCustom: () => _askNumber(
                context,
                title: context.tr('Hambatan total'),
                unit: 'Ω',
                current: part.value,
                onValue: cubit.setValue,
              ),
            ),
            Row(
              children: [
                Text(context.tr('Wiper')),
                Expanded(
                  child: Slider(
                    value: part.variant.clamp(0, 100).toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    label: '${part.variant}%',
                    onChangeStart: (_) => cubit.beginDrag(),
                    onChanged: (v) => cubit.setWiper(v.round()),
                  ),
                ),
                SizedBox(width: 40, child: Text('${part.variant}%')),
              ],
            ),
          ],
        );
      case PartKind.capacitor:
        editor = _chips<void>(
          context,
          values: _caps,
          format: formatMicrofarads,
          onPick: cubit.setValue,
          onCustom: () => _askNumber(
            context,
            title: context.tr('Kapasitansi'),
            unit: 'µF',
            current: part.value,
            onValue: cubit.setValue,
          ),
        );
      case PartKind.esp32:
        editor = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Papan ESP32: pin 3V3 dan VIN menjadi sumber daya, GND menjadi acuan 0 V. Dua belas pin GPIO diatur lewat program blok.',
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => showProgramEditor(context, part.id),
                  icon: const Icon(Icons.account_tree_outlined),
                  label: Text(
                    part.program.isEmpty
                        ? context.tr('Susun program')
                        : context.tr('Ubah program ({n} blok)', {
                            'n': part.program.length,
                          }),
                  ),
                ),
                if (part.program.isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    onPressed: () => cubit.setProgram(part.id, const []),
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: Text(context.tr('Kosongkan')),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _Esp32PinTable(
              part: part,
              solution: solution,
              gpio: gpio,
            ),
          ],
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(_iconOf(part.kind), color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              context.tr(part.kind.label),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              tooltip: context.tr('Tutup'),
              icon: const Icon(Icons.close),
              onPressed: cubit.clearSelection,
            ),
          ],
        ),
        editor,
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: cubit.rotateSelected,
              icon: const Icon(Icons.rotate_right),
              label: Text(context.tr('Putar')),
            ),
            OutlinedButton.icon(
              onPressed: cubit.duplicateSelected,
              icon: const Icon(Icons.copy),
              label: Text(context.tr('Duplikat')),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
              onPressed: cubit.deleteSelected,
              icon: const Icon(Icons.delete_outline),
              label: Text(context.tr('Hapus')),
            ),
          ],
        ),
      ],
    );
  }
}

class _Esp32PinTable extends StatelessWidget {
  const _Esp32PinTable({
    required this.part,
    required this.solution,
    required this.gpio,
  });

  final PlacedPart part;
  final CircuitSolution? solution;
  final Map<String, GpioDrive> gpio;

  String _roleLabel(BuildContext context, Esp32Role role) => switch (role) {
    Esp32Role.supply3v3 => context.tr('Daya 3,3 V'),
    Esp32Role.ground => context.tr('Acuan 0 V'),
    Esp32Role.supply5v => context.tr('Daya 5 V'),
    Esp32Role.gpio => 'GPIO',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD5E6DF)),
      ),
      child: Column(
        children: [
          for (var pin = 0; pin < esp32Pins.length; pin++)
            Builder(
              builder: (context) {
                final info = esp32Pins[pin];
                final volts = solution?.pinVoltages['${part.id}:$pin'];
                final drive = gpio['${part.id}:$pin'] ?? GpioDrive.input;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 62,
                        child: Text(
                          info.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _roleLabel(context, info.role),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      if (info.isGpio)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: switch (drive) {
                              GpioDrive.high => const Color(0xFF22C55E),
                              GpioDrive.low => const Color(0xFF64748B),
                              GpioDrive.input => const Color(0xFFE2E8F0),
                            },
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            drive.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: drive == GpioDrive.input
                                  ? const Color(0xFF334155)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 56,
                        child: Text(
                          volts == null ? '—' : formatVolts(volts),
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _WirePanel extends StatelessWidget {
  const _WirePanel();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CircuitEditorCubit>();

    return Row(
      children: [
        const Icon(Icons.cable, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(context.tr('Kabel terpilih'))),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
          onPressed: cubit.deleteSelected,
          icon: const Icon(Icons.delete_outline),
          label: Text(context.tr('Hapus kabel')),
        ),
        IconButton(
          tooltip: context.tr('Tutup'),
          icon: const Icon(Icons.close),
          onPressed: cubit.clearSelection,
        ),
      ],
    );
  }
}

class _SimulationPanel extends StatelessWidget {
  const _SimulationPanel({required this.state});

  final CircuitEditorState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CircuitEditorCubit>();
    final solution = state.solution;
    final part = state.selectedPart;
    final reading = part == null ? null : solution?.readings[part.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.play_circle, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Text(
              context.tr('Simulasi berjalan'),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (state.needsClock) ...[
              const Spacer(),
              Text(
                context.tr('Waktu {t} s', {
                  't': state.simTime.toStringAsFixed(2),
                }),
                style: theme.textTheme.labelLarge,
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          context.tr(
            'Ketuk saklar untuk membuka atau menutupnya. Ketuk komponen lain untuk melihat bacaannya.',
          ),
          style: theme.textTheme.bodySmall,
        ),
        if (state.hasEsp32) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.memory, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.esp32Part == null
                      ? 'ESP32'
                      : state.esp32Part!.program.isEmpty
                      ? context.tr('ESP32 · belum ada program')
                      : context.tr('ESP32 · {n} blok berjalan', {
                          'n': state.esp32Part!.program.length,
                        }),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (state.esp32Part != null)
                TextButton.icon(
                  onPressed: () =>
                      showProgramEditor(context, state.esp32Part!.id),
                  icon: const Icon(Icons.account_tree_outlined, size: 18),
                  label: Text(context.tr('Program')),
                ),
            ],
          ),
        ],
        if (state.needsClock) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final s in const [1, 2, 5])
                ChoiceChip(
                  label: Text('${s}x'),
                  selected: state.simSpeed == s,
                  onSelected: (_) => cubit.setSimSpeed(s),
                ),
              OutlinedButton.icon(
                onPressed: cubit.resetSimTime,
                icon: const Icon(Icons.restart_alt),
                label: Text(
                  state.hasCapacitor
                      ? context.tr('Kosongkan kapasitor')
                      : context.tr('Ulangi program'),
                ),
              ),
            ],
          ),
        ],
        if (part != null && part.kind == PartKind.potentiometer) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Text(context.tr('Wiper')),
              Expanded(
                child: Slider(
                  value: part.variant.clamp(0, 100).toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 100,
                  label: '${part.variant}%',
                  onChanged: (v) => cubit.setWiper(v.round()),
                ),
              ),
              SizedBox(width: 40, child: Text('${part.variant}%')),
            ],
          ),
        ],
        if (part != null && reading != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  part.kind.label,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.tr('Tegangan:')} ${formatVolts(reading.voltage.abs() < 1e-6 ? 0 : reading.voltage)}',
                ),
                Text(
                  '${context.tr('Arus:')} ${formatCurrent(reading.current)}',
                ),
                Text('${context.tr('Daya:')} ${formatPower(reading.power)}'),
                if (reading.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      reading.note!,
                      style: TextStyle(
                        color: reading.overload ? Colors.red.shade700 : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (solution != null && solution.warnings.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final w in solution.warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber, size: 18, color: Colors.orange.shade800),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w, style: theme.textTheme.bodySmall)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}