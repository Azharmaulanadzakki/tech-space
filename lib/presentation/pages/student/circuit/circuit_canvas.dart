import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/circuit/circuit_format.dart';
import '../../../../domain/circuit/circuit_geometry.dart';
import '../../../../domain/circuit/circuit_models.dart';
import '../../../../domain/circuit/circuit_program.dart';
import '../../../../domain/circuit/circuit_solver.dart';

/// Posisi dan zoom kanvas. Disimpan di luar widget supaya halaman bisa
/// menambah komponen di tengah layar dan mengatur ulang tampilan.
class CircuitViewport {
  double scale = 1;
  Offset offset = Offset.zero;
  Size size = Size.zero;
  bool initialized = false;

  Offset toWorld(Offset screen) => (screen - offset) / scale;

  Offset get centerWorld => toWorld(Offset(size.width / 2, size.height / 2));

  /// Menampilkan seluruh rangkaian di tengah layar.
  void fit(CircuitDoc doc) {
    if (size.isEmpty) return;

    Rect bounds;
    if (doc.parts.isEmpty) {
      bounds = const Rect.fromLTWH(60, 60, 360, 240);
    } else {
      var minX = double.infinity;
      var minY = double.infinity;
      var maxX = -double.infinity;
      var maxY = -double.infinity;
      for (final p in doc.parts) {
        // Papan ESP32 jauh lebih besar dari komponen dua pin.
        final padX = p.kind == PartKind.esp32 ? 96.0 : 60.0;
        final padY = p.kind == PartKind.esp32 ? 100.0 : 60.0;
        minX = math.min(minX, p.x - padX);
        minY = math.min(minY, p.y - padY);
        maxX = math.max(maxX, p.x + padX);
        maxY = math.max(maxY, p.y + padY);
      }
      bounds = Rect.fromLTRB(minX, minY, maxX, maxY);
    }

    // Papan breadboard digambar beberapa petak di luar komponen.
    if (doc.board == BoardKind.breadboard) {
      bounds = bounds.inflate(CircuitDoc.grid * 3);
    }

    final s = math.min(
      size.width / (bounds.width + 80),
      size.height / (bounds.height + 80),
    );
    scale = math.max(0.4, math.min(s, 1.4));
    offset = Offset(size.width / 2, size.height / 2) - bounds.center * scale;
    initialized = true;
  }
}

class CircuitCanvas extends StatefulWidget {
  const CircuitCanvas({
    super.key,
    required this.viewport,
    required this.doc,
    required this.solution,
    required this.selectedPartId,
    required this.selectedWireId,
    required this.pendingPin,
    required this.simulating,
    this.gpio = const {},
    required this.onTap,
    required this.onDragStart,
    required this.onDragPart,
    required this.onDragEnd,
  });

  final CircuitViewport viewport;
  final CircuitDoc doc;
  final CircuitSolution? solution;
  final String? selectedPartId;
  final String? selectedWireId;
  final PinRef? pendingPin;
  final bool simulating;
  final Map<String, GpioDrive> gpio;
  final ValueChanged<CircuitHit> onTap;
  final VoidCallback onDragStart;
  final void Function(String partId, double x, double y) onDragPart;
  final VoidCallback onDragEnd;

  @override
  State<CircuitCanvas> createState() => _CircuitCanvasState();
}

class _CircuitCanvasState extends State<CircuitCanvas> {
  Offset _startFocal = Offset.zero;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  String? _dragId;
  Offset _grab = Offset.zero;
  bool _dragMoved = false;

  CircuitViewport get _vp => widget.viewport;

  math.Point<double> _point(Offset world) =>
      math.Point<double>(world.dx, world.dy);

  /// Ukuran sentuh tetap sekitar 18 piksel layar berapa pun zoom-nya.
  double get _touchRadius => 18 / _vp.scale;

  void _onScaleStart(ScaleStartDetails d) {
    _startFocal = d.localFocalPoint;
    _startScale = _vp.scale;
    _startOffset = _vp.offset;
    _dragId = null;
    _dragMoved = false;

    if (d.pointerCount != 1 || widget.simulating) return;

    final world = _vp.toWorld(d.localFocalPoint);
    final hit = hitTest(
      widget.doc,
      _point(world),
      pinRadius: _touchRadius,
      wireTolerance: _touchRadius / 2,
    );
    if (hit is HitPart) {
      final part = widget.doc.partById(hit.partId);
      if (part != null) {
        _dragId = part.id;
        _grab = Offset(world.dx - part.x, world.dy - part.y);
      }
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount >= 2) {
      final newScale = math.max(0.3, math.min(_startScale * d.scale, 3.0));
      final worldFocal = (_startFocal - _startOffset) / _startScale;
      _vp.scale = newScale;
      _vp.offset = d.localFocalPoint - worldFocal * newScale;
      setState(() {});
      return;
    }

    final id = _dragId;
    if (id != null) {
      if (!_dragMoved) {
        _dragMoved = true;
        widget.onDragStart();
      }
      final world = _vp.toWorld(d.localFocalPoint);
      widget.onDragPart(id, world.dx - _grab.dx, world.dy - _grab.dy);
      return;
    }

    _vp.offset += d.focalPointDelta;
    setState(() {});
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_dragMoved) widget.onDragEnd();
    _dragId = null;
    _dragMoved = false;
  }

  void _onTapUp(TapUpDetails d) {
    final world = _vp.toWorld(d.localPosition);
    widget.onTap(
      hitTest(
        widget.doc,
        _point(world),
        pinRadius: _touchRadius,
        wireTolerance: _touchRadius / 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (_vp.size != size) _vp.size = size;
        if (!_vp.initialized) _vp.fit(widget.doc);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _onTapUp,
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          child: CustomPaint(
            size: Size.infinite,
            painter: _CircuitPainter(
              doc: widget.doc,
              viewport: _vp,
              solution: widget.solution,
              selectedPartId: widget.selectedPartId,
              selectedWireId: widget.selectedWireId,
              pendingPin: widget.pendingPin,
              gpio: widget.gpio,
              labelStyle: DefaultTextStyle.of(context).style,
            ),
          ),
        );
      },
    );
  }
}

class _CircuitPainter extends CustomPainter {
  _CircuitPainter({
    required this.doc,
    required this.viewport,
    required this.solution,
    required this.selectedPartId,
    required this.selectedWireId,
    required this.pendingPin,
    required this.gpio,
    required this.labelStyle,
  });

  final CircuitDoc doc;
  final CircuitViewport viewport;
  final CircuitSolution? solution;
  final String? selectedPartId;
  final String? selectedWireId;
  final PinRef? pendingPin;
  final Map<String, GpioDrive> gpio;

  /// Gaya teks dasar dari tema, supaya label kanvas ikut tipografi aplikasi.
  final TextStyle labelStyle;

  static const _bg = Color(0xFFF5FAF8);
  static const _gridColor = Color(0xFFC4D9D1);
  static const _wireColor = Color(0xFF0F766E);
  static const _ink = Color(0xFF0B2E29);

  static Color _alpha(Color c, double a) =>
      c.withAlpha((math.max(0.0, math.min(1.0, a)) * 255).round());

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _bg);
    canvas.save();
    canvas.translate(viewport.offset.dx, viewport.offset.dy);
    canvas.scale(viewport.scale);

    if (doc.board == BoardKind.breadboard) _breadboard(canvas, size);
    _grid(canvas, size);
    _wires(canvas);
    for (final p in doc.parts) {
      _part(canvas, p);
    }
    _pins(canvas);

    canvas.restore();
  }

  /// Latar breadboard: papan, rel daya atas dan bawah, dan lubang komponen.
  /// Hanya tampilan; sambungan tetap memakai kabel.
  void _breadboard(Canvas canvas, Size size) {
    var minX = -60.0;
    var minY = -60.0;
    var maxX = 460.0;
    var maxY = 340.0;
    if (doc.parts.isNotEmpty) {
      for (final p in doc.parts) {
        minX = math.min(minX, p.x - 80);
        minY = math.min(minY, p.y - 100);
        maxX = math.max(maxX, p.x + 80);
        maxY = math.max(maxY, p.y + 100);
      }
    }

    final step = CircuitDoc.grid;
    final left = (minX / step).floor() * step - step * 2;
    final top = (minY / step).floor() * step - step * 3;
    final right = (maxX / step).ceil() * step + step * 2;
    final bottom = (maxY / step).ceil() * step + step * 3;

    final board = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, top, right, bottom),
      const Radius.circular(14),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFFE7EEE9));
    canvas.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFCBD8D0),
    );

    final hole = Paint()..color = const Color(0xFFB6C6BC);
    final points = <Offset>[];
    for (var y = top + step * 2; y <= bottom - step * 2; y += step) {
      for (var x = left + step * 2; x <= right - step * 2; x += step) {
        points.add(Offset(x, y));
      }
    }
    if (points.length <= 9000) {
      for (final p in points) {
        canvas.drawCircle(p, 2.4, hole);
      }
    }

    // Rel daya: merah di atas, biru di bawah.
    for (final rail in [
      (top + step * 0.9, const Color(0xFFEF4444)),
      (bottom - step * 0.9, const Color(0xFF3B82F6)),
    ]) {
      canvas.drawLine(
        Offset(left + step, rail.$1),
        Offset(right - step, rail.$1),
        Paint()
          ..color = _alpha(rail.$2, 0.55)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
      for (var x = left + step * 2; x <= right - step * 2; x += step) {
        canvas.drawCircle(Offset(x, rail.$1), 2.2, Paint()..color = rail.$2);
      }
    }
  }

  void _grid(Canvas canvas, Size size) {
    final step = viewport.scale < 0.6 ? CircuitDoc.grid * 5 : CircuitDoc.grid;
    final left = -viewport.offset.dx / viewport.scale;
    final top = -viewport.offset.dy / viewport.scale;
    final right = left + size.width / viewport.scale;
    final bottom = top + size.height / viewport.scale;

    final count = ((right - left) / step) * ((bottom - top) / step);
    if (count > 8000) return;

    final points = <Offset>[];
    for (var x = (left / step).floor() * step; x <= right; x += step) {
      for (var y = (top / step).floor() * step; y <= bottom; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      points,
      Paint()
        ..color = _gridColor
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  void _wires(Canvas canvas) {
    for (final w in doc.wires) {
      final pts = wirePath(doc, w);
      if (pts.length < 2) continue;

      final path = Path()..moveTo(pts.first.x, pts.first.y);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].x, pts[i].y);
      }
      final selected = w.id == selectedWireId;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 5 : 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = selected ? AppColors.primary : _wireColor,
      );
    }
  }

  void _part(Canvas canvas, PlacedPart p) {
    final reading = solution?.readings[p.id];
    final glow = reading?.glow ?? 0;

    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.rotate(p.rotation * math.pi / 2);

    final line = Paint()
      ..color = _ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (p.kind != PartKind.esp32) {
      canvas.drawLine(const Offset(-40, 0), const Offset(-24, 0), line);
      canvas.drawLine(const Offset(24, 0), const Offset(40, 0), line);
    }

    switch (p.kind) {
      case PartKind.battery:
        {
          final body = RRect.fromRectAndRadius(
            const Rect.fromLTRB(-24, -16, 24, 16),
            const Radius.circular(6),
          );
          canvas.drawRRect(body, Paint()..color = AppColors.primary);
          final white = Paint()
            ..color = Colors.white
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(const Offset(-16, 0), const Offset(-8, 0), white);
          canvas.drawLine(const Offset(-12, -4), const Offset(-12, 4), white);
          canvas.drawLine(const Offset(8, 0), const Offset(16, 0), white);
          if (reading?.overload ?? false) {
            canvas.drawRRect(
              body,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3
                ..color = Colors.red,
            );
          }
        }
      case PartKind.resistor:
        {
          final body = RRect.fromRectAndRadius(
            const Rect.fromLTRB(-24, -9, 24, 9),
            const Radius.circular(3),
          );
          canvas.drawRRect(body, Paint()..color = const Color(0xFFE9D8A6));
          canvas.drawRRect(
            body,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = (reading?.overload ?? false) ? Colors.red : _ink,
          );
          final band = Paint()
            ..strokeWidth = 3
            ..color = const Color(0xFF7C2D12);
          canvas.drawLine(const Offset(-12, -9), const Offset(-12, 9), band);
          canvas.drawLine(const Offset(-4, -9), const Offset(-4, 9), band);
          canvas.drawLine(const Offset(4, -9), const Offset(4, 9), band);
        }
      case PartKind.led:
        {
          final base = Color(p.ledColor.argb);
          if (glow > 0.02) {
            canvas.drawCircle(
              Offset.zero,
              22 + 14 * glow,
              Paint()
                ..color = _alpha(base, 0.55 * glow)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
            );
          }
          final tri = Path()
            ..moveTo(-12, -14)
            ..lineTo(-12, 14)
            ..lineTo(14, 0)
            ..close();
          canvas.drawPath(
            tri,
            Paint()..color = glow > 0.02 ? base : _alpha(base, 0.35),
          );
          canvas.drawPath(
            tri,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..strokeJoin = StrokeJoin.round
              ..color = (reading?.overload ?? false) ? Colors.red : _ink,
          );
          canvas.drawLine(const Offset(14, -14), const Offset(14, 14), line);
          canvas.drawLine(const Offset(-24, 0), const Offset(-12, 0), line);
          canvas.drawLine(const Offset(14, 0), const Offset(24, 0), line);
        }
      case PartKind.toggleSwitch:
        {
          final dot = Paint()..color = _ink;
          canvas.drawCircle(const Offset(-24, 0), 3.5, dot);
          canvas.drawCircle(const Offset(24, 0), 3.5, dot);
          canvas.drawLine(
            const Offset(-24, 0),
            p.isClosed ? const Offset(24, 0) : const Offset(18, -18),
            Paint()
              ..color = p.isClosed ? AppColors.primary : _ink
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round,
          );
        }
      case PartKind.lamp:
        {
          if (glow > 0.02) {
            canvas.drawCircle(
              Offset.zero,
              24 + 14 * glow,
              Paint()
                ..color = _alpha(const Color(0xFFFACC15), 0.6 * glow)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
            );
          }
          canvas.drawCircle(
            Offset.zero,
            15,
            Paint()
              ..color =
                  Color.lerp(Colors.white, const Color(0xFFFDE047), glow) ??
                  Colors.white,
          );
          canvas.drawCircle(
            Offset.zero,
            15,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = (reading?.overload ?? false) ? Colors.red : _ink,
          );
          final x = Paint()
            ..color = _ink
            ..strokeWidth = 2;
          canvas.drawLine(const Offset(-8, -8), const Offset(8, 8), x);
          canvas.drawLine(const Offset(-8, 8), const Offset(8, -8), x);
        }

      case PartKind.diode:
        {
          canvas.drawLine(const Offset(-24, 0), const Offset(-12, 0), line);
          canvas.drawLine(const Offset(14, 0), const Offset(24, 0), line);
          final tri = Path()
            ..moveTo(-12, -14)
            ..lineTo(-12, 14)
            ..lineTo(14, 0)
            ..close();
          canvas.drawPath(tri, Paint()..color = const Color(0xFF64748B));
          canvas.drawPath(
            tri,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..strokeJoin = StrokeJoin.round
              ..color = (reading?.overload ?? false) ? Colors.red : _ink,
          );
          canvas.drawLine(const Offset(14, -14), const Offset(14, 14), line);
        }
      case PartKind.potentiometer:
        {
          final body = RRect.fromRectAndRadius(
            const Rect.fromLTRB(-24, -9, 24, 9),
            const Radius.circular(3),
          );
          canvas.drawRRect(body, Paint()..color = const Color(0xFFE9D8A6));
          canvas.drawRRect(
            body,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = (reading?.overload ?? false) ? Colors.red : _ink,
          );
          final pos = math.max(0, math.min(100, p.variant));
          final wx = (pos - 50) / 50 * 18;
          canvas.drawLine(const Offset(0, 38), const Offset(0, 28), line);
          canvas.drawLine(Offset(0, 28), Offset(wx, 28), line);
          canvas.drawLine(Offset(wx, 28), Offset(wx, 16), line);
          canvas.drawPath(
            Path()
              ..moveTo(wx, 9)
              ..lineTo(wx - 5, 17)
              ..lineTo(wx + 5, 17)
              ..close(),
            Paint()..color = _ink,
          );
        }
      case PartKind.capacitor:
        {
          canvas.drawLine(const Offset(-24, 0), const Offset(-5, 0), line);
          canvas.drawLine(const Offset(5, 0), const Offset(24, 0), line);
          final plate = Paint()
            ..color = (reading?.overload ?? false) ? Colors.red : _ink
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(const Offset(-5, -16), const Offset(-5, 16), plate);
          canvas.drawLine(const Offset(5, -16), const Offset(5, 16), plate);
        }
      case PartKind.esp32:
        _esp32(canvas, p, reading);
    }

    if (p.id == selectedPartId) {
      final box = switch (p.kind) {
        PartKind.esp32 => const Rect.fromLTRB(-86, -88, 86, 88),
        PartKind.potentiometer => const Rect.fromLTRB(-44, -26, 44, 48),
        _ => const Rect.fromLTRB(-44, -26, 44, 26),
      };
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.primary,
      );
    }
    canvas.restore();

    _label(canvas, p, reading);
  }

  /// Papan ESP32: badan gelap, label pin di dalam, dan titik keadaan GPIO.
  void _esp32(Canvas canvas, PlacedPart p, PartReading? reading) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTRB(
        -esp32BodyHalfWidth,
        -esp32BodyHalfHeight,
        esp32BodyHalfWidth,
        esp32BodyHalfHeight,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF1F2937));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = (reading?.overload ?? false)
            ? Colors.red
            : const Color(0xFF0B1220),
    );

    final title = TextPainter(
      text: TextSpan(
        text: 'ESP32',
        style: labelStyle.copyWith(
          fontSize: 9,
          color: const Color(0x88FFFFFF),
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    title.paint(canvas, Offset(-title.width / 2, -title.height / 2));

    final leftCount = (esp32Pins.length + 1) ~/ 2;
    for (var pin = 0; pin < esp32Pins.length; pin++) {
      final onLeft = pin < leftCount;
      final row = onLeft ? pin : pin - leftCount;
      final rows = onLeft ? leftCount : esp32Pins.length - leftCount;
      final ly = (row - (rows - 1) / 2) * esp32PinGap;
      final edge = onLeft ? -esp32BodyHalfWidth : esp32BodyHalfWidth;

      canvas.drawLine(
        Offset(edge, ly),
        Offset(onLeft ? -esp32PinX : esp32PinX, ly),
        Paint()
          ..color = const Color(0xFF94A3B8)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );

      final info = esp32Pins[pin];
      final label = TextPainter(
        text: TextSpan(
          text: info.label,
          style: labelStyle.copyWith(
            fontSize: 7,
            color: info.isGpio
                ? const Color(0xFFE2E8F0)
                : const Color(0xFFFCA5A5),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(onLeft ? edge + 5 : edge - 5 - label.width, ly - label.height / 2),
      );

      if (info.isGpio) {
        final drive = gpio['${p.id}:$pin'] ?? GpioDrive.input;
        final dot = Offset(onLeft ? edge - 5 : edge + 5, ly);
        switch (drive) {
          case GpioDrive.high:
            canvas.drawCircle(dot, 3.4, Paint()..color = const Color(0xFF22C55E));
          case GpioDrive.low:
            canvas.drawCircle(dot, 3.4, Paint()..color = const Color(0xFF64748B));
          case GpioDrive.input:
            canvas.drawCircle(
              dot,
              3.4,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6
                ..color = const Color(0xFF64748B),
            );
        }
      }
    }
  }

  void _label(Canvas canvas, PlacedPart p, PartReading? reading) {
    final main = switch (p.kind) {
      PartKind.battery => formatVolts(p.value),
      PartKind.resistor => formatOhms(p.value),
      PartKind.led => L10n.isEnglish
          ? '${L10n.t(p.ledColor.label)} LED'
          : 'LED ${L10n.t(p.ledColor.label).toLowerCase()}',
      PartKind.toggleSwitch =>
        p.isClosed ? L10n.t('Tertutup') : L10n.t('Terbuka'),
      PartKind.lamp => L10n.t('Lampu'),
      PartKind.diode => L10n.t('Dioda'),
      PartKind.potentiometer => '${formatOhms(p.value)} · ${p.variant}%',
      PartKind.capacitor => formatMicrofarads(p.value),
      PartKind.esp32 => p.program.isEmpty
          ? L10n.t('ESP32 · tanpa program')
          : L10n.t('ESP32 · {n} blok', {'n': p.program.length}),
    };

    String? extra;
    if (reading != null) {
      extra = switch (p.kind) {
        PartKind.toggleSwitch => null,
        PartKind.capacitor => formatVolts(reading.voltage),
        _ => formatCurrent(reading.current),
      };
    }

    final tp = TextPainter(
      text: TextSpan(
        text: extra == null ? main : '$main\n$extra',
        style: labelStyle.copyWith(
          fontSize: 11,
          color: _ink,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();

    final dy = switch (p.kind) {
      PartKind.esp32 => esp32BodyHalfHeight + 12,
      PartKind.potentiometer => 46.0,
      _ => 30.0,
    };
    tp.paint(canvas, Offset(p.x - tp.width / 2, p.y + dy));
  }

  void _pins(Canvas canvas) {
    for (final p in doc.parts) {
      for (var i = 0; i < p.kind.pinCount; i++) {
        final pos = p.pinPosition(i);
        final center = Offset(pos.x, pos.y);
        final ref = PinRef(p.id, i);
        final connected = doc.isPinConnected(ref);

        var fill = connected ? _ink : Colors.white;
        if (p.kind == PartKind.esp32 && esp32PinAt(i).isGpio) {
          final drive = gpio['${p.id}:$i'] ?? GpioDrive.input;
          if (drive == GpioDrive.high) fill = const Color(0xFF22C55E);
          if (drive == GpioDrive.low) fill = const Color(0xFF64748B);
        }

        canvas.drawCircle(center, 5.5, Paint()..color = fill);
        canvas.drawCircle(
          center,
          5.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _ink,
        );
        if (pendingPin == ref) {
          canvas.drawCircle(
            center,
            11,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = Colors.orange,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) => true;
}
