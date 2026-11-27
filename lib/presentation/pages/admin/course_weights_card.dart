import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/entities/progress_weights.dart';

/// Kartu pengaturan bobot progress di form course.
class CourseWeightsCard extends StatelessWidget {
  const CourseWeightsCard({
    super.key,
    required this.custom,
    required this.onCustomChanged,
    required this.global,
    required this.hasGame,
    required this.preCtrl,
    required this.materialsCtrl,
    required this.gameCtrl,
    required this.postCtrl,
    required this.parsed,
    required this.onChanged,
    required this.onBalance,
    required this.onCopyGlobal,
  });

  final bool custom;
  final ValueChanged<bool> onCustomChanged;

  /// Bobot bawaan, ditampilkan sebagai acuan.
  final ProgressWeights global;
  final bool hasGame;
  final TextEditingController preCtrl;
  final TextEditingController materialsCtrl;
  final TextEditingController gameCtrl;
  final TextEditingController postCtrl;

  /// Hasil membaca isian. Null jika bobot khusus tidak dipakai.
  final WeightsParse? parsed;
  final VoidCallback onChanged;
  final VoidCallback onBalance;
  final VoidCallback onCopyGlobal;

  static String describe(ProgressWeights w) =>
      'Pre-test ${scoreText(w.preTest)} · Materi ${scoreText(w.materials)} · '
      'Simulasi ${scoreText(w.game)} · Post-test ${scoreText(w.postTest)}';

  Widget _field(TextEditingController controller, String label, {String? helper}) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, helperText: helper),
      onChanged: (_) => onChanged(),
    );
  }

  String _shareText(String name, double share) =>
      share <= 0 ? '$name: tidak dihitung' : '$name: ${scoreText(share)}%';

  Widget _preview(BuildContext context) {
    final theme = Theme.of(context);
    final result = parsed;
    if (result == null) return const SizedBox.shrink();

    final weights = result.weights;
    if (!result.ok || weights == null) {
      return Text(
        result.error ?? 'Bobot tidak valid.',
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      );
    }

    final shares = weights.shares(hasGame: hasGame);
    final labels = <(String, String)>[
      ('Pre-test', 'preTest'),
      ('Materi', 'materials'),
      if (hasGame) ('Simulasi', 'game'),
      ('Post-test', 'postTest'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final item in labels)
          Chip(label: Text(_shareText(item.$1, shares[item.$2] ?? 0))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bobot Progress',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bobot khusus course ini'),
            subtitle: Text(
              custom
                  ? 'Bobot di bawah hanya berlaku untuk course ini.'
                  : 'Memakai bobot bawaan: ${describe(global)}',
            ),
            value: custom,
            onChanged: onCustomChanged,
          ),
          if (custom) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _field(preCtrl, 'Pre-test')),
                const SizedBox(width: 12),
                Expanded(child: _field(materialsCtrl, 'Materi')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _field(
                    gameCtrl,
                    'Simulasi',
                    helper: hasGame ? null : 'Tidak dipakai (tanpa simulasi)',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _field(postCtrl, 'Post-test')),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: onBalance,
                  icon: const Icon(Icons.balance),
                  label: const Text('Genapkan jadi 100'),
                ),
                TextButton(
                  onPressed: onCopyGlobal,
                  child: const Text('Samakan dengan bawaan'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Porsi tiap aktivitas', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            _preview(context),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Bobot 0 berarti aktivitas itu tidak dihitung dan tidak wajib. Pre-test '
                'atau Post-test berbobot 0 disembunyikan dari siswa. Contoh: Pre-test 0 '
                'membuat Post-test bisa langsung dikerjakan. Total tidak harus 100: '
                'progress dinormalkan otomatis, jadi 100% tercapai saat semua aktivitas '
                'berbobot selesai. Jika course tidak punya Pre-test atau Post-test, isi '
                'bobotnya 0.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}