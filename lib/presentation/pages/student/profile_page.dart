import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/l10n.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/language/language_cubit.dart';
import '../../widgets/app_snackbar.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Keluar?')),
        content: Text(
          ctx.tr('Kamu harus login lagi untuk melanjutkan belajar.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('Batal')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('Keluar')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final name = user?.name ?? '-';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => curr.error != null,
      listener: (context, state) =>
          showAppSnackBar(context, state.error!, isError: true),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 16),
            Center(
              child: _ProfileAvatar(
                photoUrl: user?.photoUrl ?? '',
                initial: initial,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              name,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(user?.email ?? '', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Center(
              child: Chip(
                label: Text(
                  user?.isAdmin == true
                      ? context.tr('Admin')
                      : context.tr('Siswa'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => context.push('/profile/edit'),
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.tr('Edit Profil')),
            ),
            const SizedBox(height: 24),
            const _LanguageCard(),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout),
              label: Text(context.tr('Keluar')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.photoUrl, required this.initial});

  final String photoUrl;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget fallback() => ColoredBox(
      color: theme.colorScheme.primaryContainer,
      child: Center(
        child: Text(
          initial,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    return SizedBox(
      width: 88,
      height: 88,
      child: ClipOval(
        child: photoUrl.trim().isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: photoUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => fallback(),
                errorWidget: (context, url, error) => fallback(),
              ),
      ),
    );
  }
}

/// Pemilih bahasa antarmuka. Pilihan langsung berlaku dan tersimpan.
class _LanguageCard extends StatelessWidget {
  const _LanguageCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = context.watch<LanguageCubit>().state;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.translate, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                context.tr('Bahasa aplikasi'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Ganti bahasa antarmuka. Pilihan tersimpan di perangkat ini.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final language in AppLanguage.values)
                ChoiceChip(
                  label: Text(
                    language == AppLanguage.indonesian
                        ? context.tr('Bahasa Indonesia')
                        : language.label,
                  ),
                  selected: language == current,
                  onSelected: (_) =>
                      context.read<LanguageCubit>().select(language),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
