import 'dart:math' as math;

import 'circuit_models.dart';

/// Hasil menyentuh satu titik di kanvas.
sealed class CircuitHit {
  const CircuitHit();
}

final class HitPin extends CircuitHit {
  const HitPin(this.pin);

  final PinRef pin;
}

final class HitPart extends CircuitHit {
  const HitPart(this.partId);

  final String partId;
}

final class HitWire extends CircuitHit {
  const HitWire(this.wireId);

  final String wireId;
}

final class HitNothing extends CircuitHit {
  const HitNothing();
}

/// Sisi keluar sebuah pin papan ESP32: -1 kiri, 1 kanan, 0 bukan papan.
int _esp32PinSide(PlacedPart part, int pin) {
  if (part.kind != PartKind.esp32) return 0;
  final leftCount = (esp32Pins.length + 1) ~/ 2;
  return pin < leftCount ? -1 : 1;
}

double _bodyHalfWidth(PartKind kind) =>
    kind == PartKind.esp32 ? esp32BodyHalfWidth : PlacedPart.bodyHalfWidth;

double _bodyHalfHeight(PartKind kind) =>
    kind == PartKind.esp32 ? esp32BodyHalfHeight : PlacedPart.bodyHalfHeight;

bool _crossesBody(
  PlacedPart part,
  double x1,
  double x2,
  double y,
) {
  final hw = _bodyHalfWidth(part.kind);
  final hh = _bodyHalfHeight(part.kind);
  if (y < part.y - hh || y > part.y + hh) return false;
  final lo = math.min(x1, x2);
  final hi = math.max(x1, x2);
  return hi > part.x - hw && lo < part.x + hw;
}

/// Jalur kabel: dari pin A, ke samping, naik atau turun, lalu ke pin B.
///
/// Koridor vertikal dipilih dari beberapa kandidat: titik tengah, sisi luar
/// tiap komponen, dan sisi keluar tiap pin. Kandidat yang paling sedikit
/// memotong badan komponen dipakai, sehingga kabel tidak terlihat menembus
/// komponen lain.
List<math.Point<double>> wirePath(CircuitDoc doc, CircuitWire wire) {
  final a = doc.partById(wire.a.partId);
  final b = doc.partById(wire.b.partId);
  if (a == null || b == null) return const [];

  final p = a.pinPosition(wire.a.pin);
  final q = b.pinPosition(wire.b.pin);
  final base = CircuitDoc.snap((p.x + q.x) / 2);

  final aSide = _esp32PinSide(a, wire.a.pin);
  final bSide = _esp32PinSide(b, wire.b.pin);

  final candidates = <double>{
    base,
    CircuitDoc.snap(p.x - CircuitDoc.grid * 2),
    CircuitDoc.snap(p.x + CircuitDoc.grid * 2),
    CircuitDoc.snap(q.x - CircuitDoc.grid * 2),
    CircuitDoc.snap(q.x + CircuitDoc.grid * 2),
  };
  for (final part in doc.parts) {
    if (part.id == a.id || part.id == b.id) continue;
    final hw = _bodyHalfWidth(part.kind);
    candidates.add(CircuitDoc.snap(part.x - hw - CircuitDoc.grid));
    candidates.add(CircuitDoc.snap(part.x + hw + CircuitDoc.grid));
  }

  var midX = base;
  var bestScore = double.infinity;
  for (final c in candidates) {
    if (aSide < 0 && c > p.x - CircuitDoc.grid) continue;
    if (aSide > 0 && c < p.x + CircuitDoc.grid) continue;
    if (bSide < 0 && c > q.x - CircuitDoc.grid) continue;
    if (bSide > 0 && c < q.x + CircuitDoc.grid) continue;

    var crossings = 0;
    for (final part in doc.parts) {
      if (part.id == a.id || part.id == b.id) continue;
      if (_crossesBody(part, p.x, c, p.y)) crossings++;
      if (_crossesBody(part, c, q.x, q.y)) crossings++;
    }
    final score = crossings * 10000 + (c - base).abs();
    if (score < bestScore) {
      bestScore = score;
      midX = c;
    }
  }

  return [p, math.Point<double>(midX, p.y), math.Point<double>(midX, q.y), q];
}

double _segmentDistance(
  math.Point<double> p,
  math.Point<double> a,
  math.Point<double> b,
) {
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) return p.distanceTo(a);

  var t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2;
  t = math.max(0.0, math.min(1.0, t));
  return p.distanceTo(math.Point<double>(a.x + t * dx, a.y + t * dy));
}

/// Urutan prioritas: pin, lalu badan komponen, lalu kabel.
/// Komponen yang lebih belakang dalam daftar berada di atas.
CircuitHit hitTest(
  CircuitDoc doc,
  math.Point<double> point, {
  double pinRadius = 14,
  double wireTolerance = 8,
}) {
  for (var i = doc.parts.length - 1; i >= 0; i--) {
    final part = doc.parts[i];
    for (var pin = 0; pin < part.kind.pinCount; pin++) {
      if (part.pinPosition(pin).distanceTo(point) <= pinRadius) {
        return HitPin(PinRef(part.id, pin));
      }
    }
  }

  for (var i = doc.parts.length - 1; i >= 0; i--) {
    final part = doc.parts[i];
    if (part.containsBody(point.x, point.y)) return HitPart(part.id);
  }

  String? bestId;
  var best = wireTolerance;
  for (final wire in doc.wires) {
    final path = wirePath(doc, wire);
    for (var i = 0; i + 1 < path.length; i++) {
      final d = _segmentDistance(point, path[i], path[i + 1]);
      if (d <= best) {
        best = d;
        bestId = wire.id;
      }
    }
  }
  if (bestId != null) return HitWire(bestId);

  return const HitNothing();
}
