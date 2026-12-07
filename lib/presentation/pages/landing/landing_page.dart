import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../blocs/branding/branding_cubit.dart';
import '../../widgets/app_logo.dart';
import 'widgets/feature_card.dart';
import 'widgets/preview_3d_card.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  static const _features = [
    (
      Icons.menu_book_outlined,
      'Course Terstruktur',
      'Materi dari pengenalan komponen sampai troubleshooting.',
    ),
    (
      Icons.quiz_outlined,
      'Pre-Test & Post-Test',
      'Ukur peningkatan belajarmu di setiap course.',
    ),
    (
      Icons.memory_outlined,
      'Simulasi 3D',
      'Praktikum berbasis game tanpa takut salah pasang.',
    ),
    (
      Icons.insights_outlined,
      'Pantau Progress',
      'Lihat nilai dan perkembangan belajarmu.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    const _TopNav(),
                    const SizedBox(height: 52),
                    const _Hero(),
                    const SizedBox(height: 76),
                    const _FeaturesSection(features: _features),
                    const SizedBox(height: 76),
                    const _CtaPanel(),
                    const SizedBox(height: 28),
                    const _Footer(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopNav extends StatelessWidget {
  const _TopNav();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 380;

        return Row(
          children: [
            const AppLogo(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.dark,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (!compact)
              TextButton(
                onPressed: () => context.push('/login'),
                child: Text(context.tr('Masuk')),
              ),
            const SizedBox(width: 4),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => context.push('/register'),
              child: Text(context.tr('Daftar')),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('Belajar IoT · Simulasi 3D'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF475569),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.trRaw(AppStrings.tagline, AppStrings.taglineEn),
              style: theme.textTheme.displaySmall?.copyWith(
                color: AppColors.dark,
                fontWeight: FontWeight.w700,
                height: 1.12,
                letterSpacing: -1.1,
                fontSize: wide ? 44 : 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.trRaw(AppStrings.description, AppStrings.descriptionEn),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF475569),
                height: 1.65,
              ),
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.push('/register'),
                  child: Text(context.tr('Mulai Belajar')),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.push('/login'),
                  child: Text(context.tr('Masuk')),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              context.tr('Gratis · Tanpa instalasi'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        );

        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [text, const SizedBox(height: 40), const Preview3dCard()],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 11, child: text),
            const SizedBox(width: 56),
            const Expanded(flex: 9, child: Preview3dCard()),
          ],
        );
      },
    );
  }
}

class _FeaturesSection extends StatelessWidget {
  const _FeaturesSection({required this.features});

  final List<(IconData, String, String)> features;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Fitur Utama'),
          style: theme.textTheme.titleLarge?.copyWith(
            color: AppColors.dark,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('Semua yang kamu butuhkan untuk belajar IoT.'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 14.0;
            final columns = constraints.maxWidth >= 720 ? 2 : 1;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final feature in features)
                  SizedBox(
                    width: width,
                    child: FeatureCard(
                      icon: feature.$1,
                      title: context.tr(feature.$2),
                      subtitle: context.tr(feature.$3),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CtaPanel extends StatelessWidget {
  const _CtaPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(22),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 620;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Siap mulai belajar?'),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('Buat akun dan mulai course pertamamu hari ini.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFCBD5E1),
                  height: 1.5,
                ),
              ),
            ],
          );

          final button = FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => context.push('/register'),
            child: Text(context.tr('Buat akun')),
          );

          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [copy, const SizedBox(height: 20), button],
            );
          }

          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 24),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const AppLogo(size: 24),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${context.appName} · ${context.tr('Dibuat untuk SMK TKJ')}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
        ),
        Text(
          '© ${DateTime.now().year}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}
