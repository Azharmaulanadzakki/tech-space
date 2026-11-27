import 'package:flutter/material.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../domain/game/game_models.dart';
import '../../../../../domain/game/simulation_engine.dart';

/// Versi web: panggung 3D hanya tersedia di aplikasi Android.
class SmartHomeStage extends StatelessWidget {
  const SmartHomeStage({
    super.key,
    required this.mission,
    required this.installed,
    required this.wires,
    this.frame,
    this.highlightKind,
    this.onSlotTap,
    this.onFailed,
  });

  final MissionDefinition mission;
  final Map<String, String> installed;
  final Map<String, String> wires;
  final TickSnapshot? frame;
  final SlotKind? highlightKind;
  final ValueChanged<String>? onSlotTap;
  final VoidCallback? onFailed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0F172A),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.tr('Panggung 3D hanya tersedia di aplikasi Android.'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
