import 'package:flutter/material.dart';

import '../../../../../core/l10n/l10n.dart';

Future<bool> confirmSubmitDialog(
  BuildContext context, {
  required int unanswered,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr('Kirim jawaban?')),
      content: Text(
        unanswered > 0
            ? ctx.tr(
                'Masih ada {n} soal yang belum dijawab. Jawaban tidak bisa diubah setelah dikirim.',
                {'n': unanswered},
              )
            : ctx.tr('Jawaban tidak bisa diubah setelah dikirim.'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(ctx.tr('Periksa lagi')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ctx.tr('Kirim')),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<bool> confirmLeaveDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr('Keluar dari test?')),
      content: Text(
        ctx.tr(
          'Jawaban yang belum dikirim tidak tersimpan. '
          'Kamu bisa melanjutkan nanti, tetapi waktu tetap berjalan jika test ini memakai timer.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(ctx.tr('Lanjut mengerjakan')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          // Project-wide 'Keluar' means "Log out"; here it means leaving the test.
          child: Text(ctx.trRaw('Keluar', 'Leave')),
        ),
      ],
    ),
  );
  return ok ?? false;
}
