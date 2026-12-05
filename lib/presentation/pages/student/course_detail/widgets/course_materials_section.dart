import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../domain/entities/course_material.dart';
import 'material_tile.dart';

/// Daftar materi course dengan pencarian teks.
///
/// Dipisah dari halaman detail supaya state pencarian tidak ikut
/// membangun ulang seluruh halaman.
class CourseMaterialsSection extends StatefulWidget {
  const CourseMaterialsSection({
    super.key,
    required this.courseId,
    required this.materials,
    required this.completedIds,
    required this.onReturn,
  });

  final String courseId;
  final List<CourseMaterial> materials;
  final List<String> completedIds;
  final VoidCallback onReturn;

  @override
  State<CourseMaterialsSection> createState() => _CourseMaterialsSectionState();
}

class _CourseMaterialsSectionState extends State<CourseMaterialsSection> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final filtered = widget.materials.where((m) {
      if (query.isEmpty) return true;
      return m.title.toLowerCase().contains(query) ||
          m.content.toLowerCase().contains(query) ||
          m.description.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            context.tr('Materi ({n})', {'n': widget.materials.length}),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (widget.materials.isNotEmpty) ...[
          TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: context.tr('Cari materi...'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.tr('Hapus pencarian'),
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (widget.materials.isEmpty)
          Text(context.tr('Belum ada materi untuk course ini.'))
        else if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              context.tr('Tidak ada materi yang cocok dengan "{q}".', {
                'q': _query.trim(),
              }),
            ),
          )
        else
          for (final material in filtered) ...[
            MaterialTile(
              index: widget.materials.indexOf(material) + 1,
              material: material,
              done: widget.completedIds.contains(material.id),
              onTap: () => context
                  .push('/course/${widget.courseId}/material/${material.id}')
                  .then((_) => widget.onReturn()),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
