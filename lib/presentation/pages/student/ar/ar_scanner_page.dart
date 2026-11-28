import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/ar_item.dart';
import '../../../blocs/ar/ar_cubits.dart';
import '../../../widgets/ar_widgets.dart';
import '../../../widgets/state_views.dart';

class ArScannerPage extends StatelessWidget {
  const ArScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: BlocBuilder<ArListCubit, ArListState>(
        builder: (context, state) {
          final items = state.items;

          if (items == null) {
            if (state.status == ArLoadStatus.failure) {
              return ErrorView(
                message: state.error ?? context.tr('Gagal memuat model AR.'),
                onRetry: () => context.read<ArListCubit>().load(),
              );
            }
            return const LoadingView();
          }

          return RefreshIndicator(
            onRefresh: () => context.read<ArListCubit>().load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  context.tr('AR Scanner'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Lihat model 3D komponen komputer: putar di layar, letakkan di meja, atau scan marker.',
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                const _SelfTestTile(),
                const SizedBox(height: 20),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        context.tr('Belum ada model AR yang tersedia.'),
                      ),
                    ),
                  )
                else
                  for (final item in items) ...[
                    _ArItemCard(item: item),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 12),
                const _StageDemoTile(),

                const SizedBox(height: 12),
                const _GameTile(),

                const SizedBox(height: 12),
                const _DesignerTile(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SelfTestTile extends StatelessWidget {
  const _SelfTestTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Tes Render'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  context.tr(
                    'Cek apakah HP-mu bisa menampilkan 3D (tanpa internet).',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/ar/test'),
            child: Text(context.tr('Coba')),
          ),
        ],
      ),
    );
  }
}

class _ArItemCard extends StatelessWidget {
  const _ArItemCard({required this.item});

  final ArItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MarkerThumb(url: item.markerImageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () => context.push('/ar/${item.id}'),
            icon: const Icon(Icons.view_in_ar),
            label: Text(context.tr('Buka')),
          ),
        ],
      ),
    );
  }
}

class _StageDemoTile extends StatelessWidget {
  const _StageDemoTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.home_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Demo Panggung 3D (smart home)'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  context.tr(
                    'Uji ruangan 3D, pemasangan perangkat, dan simulasi IoT.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/game/stage-demo'),
            child: Text(context.tr('Coba')),
          ),
        ],
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_esports_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr('Game Smart Home (IoT)'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('Rakit, sambung kabel, dan program rumah pintar.'),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push('/game'),
              child: Text(context.tr('Main Game')),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesignerTile extends StatelessWidget {
  const _DesignerTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.developer_board, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Circuit Designer',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Rancang dan simulasikan rangkaian listrik: LED, resistor, saklar, dan lampu.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push('/designer'),
              child: Text(context.tr('Buka Circuit Designer')),
            ),
          ),
        ],
      ),
    );
  }
}
