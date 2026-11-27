import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_program.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_solver.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_templates.dart';
import 'package:smk_tkj_lms/presentation/pages/student/circuit/circuit_canvas.dart';

CircuitDoc _template(String id) {
  final t = circuitTemplates.firstWhere((t) => t.id == id);
  return t.build('x', t.title);
}

Widget _wrap(CircuitDoc doc, {Map<String, GpioDrive> gpio = const {}}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 800,
        height: 700,
        child: CircuitCanvas(
          viewport: CircuitViewport(),
          doc: doc,
          solution: CircuitSolver.solve(doc),
          selectedPartId: 'p1',
          selectedWireId: null,
          pendingPin: null,
          simulating: true,
          gpio: gpio,
          onTap: (_) {},
          onDragStart: () {},
          onDragPart: (_, _, _) {},
          onDragEnd: () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('kanvas menggambar papan ESP32 tanpa galat', (tester) async {
    await tester.pumpWidget(
      _wrap(_template('esp32-blink'), gpio: const {'p1:8': GpioDrive.high}),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('kanvas menggambar breadboard tanpa galat', (tester) async {
    final doc = _template('esp32-switch').withBoard(BoardKind.breadboard);
    await tester.pumpWidget(_wrap(doc));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('kanvas tetap aman untuk dokumen kosong', (tester) async {
    const doc = CircuitDoc(id: 'e', name: 'kosong', board: BoardKind.breadboard);
    await tester.pumpWidget(_wrap(doc));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
