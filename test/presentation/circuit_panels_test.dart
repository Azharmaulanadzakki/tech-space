import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_program.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_store.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_templates.dart';
import 'package:smk_tkj_lms/presentation/blocs/circuit/circuit_editor_cubit.dart';
import 'package:smk_tkj_lms/presentation/pages/student/circuit/circuit_panels.dart';

class _FakeStore implements CircuitStore {
  final List<CircuitDoc> docs = [];

  @override
  Future<List<CircuitDoc>> loadAll(String userId) async => docs;

  @override
  Future<void> save(String userId, CircuitDoc doc) async {
    docs
      ..removeWhere((d) => d.id == doc.id)
      ..insert(0, doc);
  }

  @override
  Future<void> delete(String userId, String docId) async {
    docs.removeWhere((d) => d.id == docId);
  }
}

CircuitDoc _template(String id) {
  final t = circuitTemplates.firstWhere((t) => t.id == id);
  return t.build('x', t.title);
}

void main() {
  testWidgets('panel ESP32 menampilkan daftar pin dan tombol program', (
    tester,
  ) async {
    final cubit = CircuitEditorCubit(
      store: _FakeStore(),
      userId: 'u',
      docId: 'd',
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<CircuitEditorCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(
            body: CircuitBottomPanel(
              state: CircuitEditorState(
                doc: _template('esp32-blink'),
                selectedPartId: 'p1',
              ),
              onAddPart: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('GPIO14'), findsOneWidget);
    expect(find.text('3V3'), findsOneWidget);
    expect(find.textContaining('Ubah program'), findsOneWidget);
  });

  testWidgets('panel simulasi menampilkan status program ESP32', (tester) async {
    final cubit = CircuitEditorCubit(
      store: _FakeStore(),
      userId: 'u',
      docId: 'd',
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<CircuitEditorCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(
            body: CircuitBottomPanel(
              state: CircuitEditorState(
                doc: _template('esp32-blink'),
                simulating: true,
              ),
              onAddPart: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('blok berjalan'), findsOneWidget);
    expect(find.text('Program'), findsOneWidget);
  });

  testWidgets('editor program menambah dan menghapus blok', (tester) async {
    final doc = _template('esp32-blink');
    final store = _FakeStore()..docs.add(doc);
    final cubit = CircuitEditorCubit(store: store, userId: 'u', docId: doc.id);
    addTearDown(cubit.close);
    await cubit.load();
    cubit.tapPart('p1');

    await tester.pumpWidget(
      BlocProvider<CircuitEditorCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(
            body: BlocBuilder<CircuitEditorCubit, CircuitEditorState>(
              builder: (context, state) => CircuitBottomPanel(
                state: state,
                onAddPart: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(cubit.state.doc!.partById('p1')!.program.length, 1);

    await tester.tap(find.textContaining('Ubah program'));
    await tester.pumpAndSettle();
    expect(find.text('Program blok'), findsOneWidget);

    // Tambah blok tunggu lewat dialog.
    await tester.tap(find.text('Tunggu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final program = cubit.state.doc!.partById('p1')!.program;
    expect(program.length, 2);
    expect(program.last, isA<WaitBlock>());

    // Hapus blok pertama.
    await tester.tap(find.byTooltip('Hapus').first);
    await tester.pumpAndSettle();
    expect(cubit.state.doc!.partById('p1')!.program.length, 1);
    expect(tester.takeException(), isNull);
  });
}
