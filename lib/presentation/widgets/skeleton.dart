import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';

/// Blok abu-abu netral untuk placeholder skeleton.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 8,
    this.color,
  });

  final double? width;
  final double height;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color:
            color ?? theme.colorScheme.surfaceContainerHighest.withAlpha(140),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.width, this.height = 12, this.color});

  final double? width;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: width, height: height, radius: 6, color: color);
}

class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          const SkeletonBox(width: 42, height: 42, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(
                  width: MediaQuery.sizeOf(context).width * 0.42,
                  height: 14,
                ),
                const SizedBox(height: 8),
                SkeletonLine(width: MediaQuery.sizeOf(context).width * 0.62),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton halaman generik: header, kartu statistik, dan daftar.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: context.tr('Memuat data...'),
      container: true,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    const SkeletonBox(width: 46, height: 46, radius: 14),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonLine(width: 170, height: 18),
                        SizedBox(height: 8),
                        SkeletonLine(width: 110, height: 12),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: const [
                    Expanded(child: SkeletonBox(height: 88, radius: 14)),
                    SizedBox(width: 10),
                    Expanded(child: SkeletonBox(height: 88, radius: 14)),
                    SizedBox(width: 10),
                    Expanded(child: SkeletonBox(height: 88, radius: 14)),
                  ],
                ),
                const SizedBox(height: 24),
                const SkeletonLine(width: 150, height: 16),
                const SizedBox(height: 12),
                for (var i = 0; i < 4; i++) ...[
                  const SkeletonListTile(),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Center(
                  child: SkeletonLine(
                    width: 120,
                    height: 10,
                    color: theme.colorScheme.outlineVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
