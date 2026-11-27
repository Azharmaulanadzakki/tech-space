String _trim(double v) {
  if (v == v.roundToDouble()) return v.round().toString();
  return v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String formatOhms(double ohms) {
  if (ohms >= 1e6) return '${_trim(ohms / 1e6)} MΩ';
  if (ohms >= 1e3) return '${_trim(ohms / 1e3)} kΩ';
  return '${_trim(ohms)} Ω';
}

String formatVolts(double volts) => '${_trim(volts)} V';

String formatCurrent(double amps) {
  final a = amps.abs() < 1e-9 ? 0.0 : amps;
  if (a.abs() >= 1) return '${a.toStringAsFixed(2)} A';
  return '${(a * 1000).toStringAsFixed(1)} mA';
}

String formatPower(double watts) {
  final w = watts.abs() < 1e-9 ? 0.0 : watts;
  if (w.abs() >= 1) return '${w.toStringAsFixed(2)} W';
  return '${(w * 1000).toStringAsFixed(1)} mW';
}

String formatMicrofarads(double microfarads) {
  if (microfarads >= 1000) return '${_trim(microfarads / 1000)} mF';
  return '${_trim(microfarads)} µF';
}
