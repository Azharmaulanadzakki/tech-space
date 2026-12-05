import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../domain/entities/course_review.dart';
import '../../../../../domain/entities/user_entity.dart';
import '../../../../blocs/auth/auth_bloc.dart';
import '../../../../blocs/course_review/course_review_cubit.dart';
import '../../../../widgets/app_snackbar.dart';

class CourseReviewsSection extends StatelessWidget {
  const CourseReviewsSection({super.key, required this.courseId});

  final String courseId;

  Future<void> _openSheet(
    BuildContext context,
    UserEntity user,
    CourseReview? mine,
  ) async {
    final cubit = context.read<CourseReviewCubit>();
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _ReviewSheet(courseId: courseId, user: user, initial: mine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<CourseReviewCubit>().state;
    final user = context.watch<AuthBloc>().state.user;
    final mine = user == null ? null : state.reviewOf(user.uid);
    final average = state.averageRating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              context.tr('Rating & Ulasan'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (average != null) ...[
              const Icon(Icons.star, size: 18, color: Color(0xFFF59E0B)),
              const SizedBox(width: 4),
              Text(
                average.toStringAsFixed(1),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '(${state.reviews.length})',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if ((state.status == CourseReviewStatus.initial ||
                state.status == CourseReviewStatus.loading) &&
            state.reviews.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (state.status == CourseReviewStatus.failure &&
            state.reviews.isEmpty)
          Row(
            children: [
              Expanded(
                child: Text(
                  state.error ?? context.tr('Gagal memuat ulasan.'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.read<CourseReviewCubit>().load(courseId),
                child: Text(context.tr('Coba Lagi')),
              ),
            ],
          )
        else if (state.reviews.isEmpty)
          Text(
            context.tr('Belum ada ulasan untuk course ini.'),
            style: theme.textTheme.bodySmall,
          )
        else
          for (final review in state.reviews.take(5)) ...[
            _ReviewTile(review: review),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 4),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: user == null
              ? null
              : () => _openSheet(context, user, mine),
          icon: Icon(mine == null ? Icons.star_border : Icons.edit_outlined),
          label: Text(
            mine == null
                ? context.tr('Beri rating')
                : context.tr('Ubah ulasan'),
          ),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final CourseReview review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = review.userName.trim().isEmpty
        ? '?'
        : review.userName.trim()[0].toUpperCase();
    final at = review.updatedAt ?? review.createdAt;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  initial,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  review.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _Stars(value: review.rating.toDouble(), size: 14),
            ],
          ),
          if (review.hasComment) ...[
            const SizedBox(height: 6),
            Text(review.comment, style: theme.textTheme.bodySmall),
          ],
          if (at != null) ...[
            const SizedBox(height: 4),
            Text(
              formatDateTime(at),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({
    required this.courseId,
    required this.user,
    this.initial,
  });

  final String courseId;
  final UserEntity user;
  final CourseReview? initial;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int _rating;
  late final TextEditingController _comment;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.initial?.rating ?? 5;
    _comment = TextEditingController(text: widget.initial?.comment ?? '');
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final ok = await context.read<CourseReviewCubit>().submit(
      CourseReview(
        id: '${widget.user.uid}_${widget.courseId}',
        courseId: widget.courseId,
        userId: widget.user.uid,
        userName: widget.user.name,
        rating: _rating,
        comment: _comment.text,
        userPhotoUrl: widget.user.photoUrl,
        createdAt: widget.initial?.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _saving = false);
      final error = context.read<CourseReviewCubit>().state.error;
      showAppSnackBar(
        context,
        error ?? context.tr('Gagal menyimpan ulasan. Coba lagi.'),
        isError: true,
      );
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
            widget.initial == null
                ? context.tr('Beri rating')
                : context.tr('Ubah ulasan'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i',
                  onPressed: _saving ? null : () => setState(() => _rating = i),
                  icon: Icon(
                    i <= _rating ? Icons.star : Icons.star_border,
                    color: const Color(0xFFF59E0B),
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            enabled: !_saving,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: context.tr('Komentar (opsional)'),
              hintText: context.tr(
                'Tulis pengalamanmu mengikuti course ini...',
              ),
              alignLabelWithHint: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.tr('Kirim ulasan')),
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, this.size = 16});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            value >= i
                ? Icons.star
                : value > i - 1
                ? Icons.star_half
                : Icons.star_border,
            size: size,
            color: const Color(0xFFF59E0B),
          ),
      ],
    );
  }
}
