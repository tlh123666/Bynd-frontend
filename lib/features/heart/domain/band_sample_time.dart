// Check the original wall clock before converting a zoned timestamp to local
// time. DateTime.tryParse alone rolls dates like April 31 into the next month.
final _bandTimestamp = RegExp(
  r'^(\d{4})-?(\d{2})-?(\d{2})'
  r'(?:[ T](\d{2})(?::?(\d{2})(?::?(\d{2})(?:[.,]\d+)?)?)?'
  r'(?: ?(?:[Zz]|[+-](\d{2})(?::?(\d{2}))?))?)?$',
);

DateTime? bandLocalSampleTime(Object? value) {
  // Normalize the V8 date prefix only, preserving fractional seconds.
  final text = '$value'.trim().replaceFirstMapped(
    RegExp(r'^(\d{4})\.(\d{2})\.(\d{2})'),
    (m) => '${m[1]}-${m[2]}-${m[3]}',
  );
  final match = _bandTimestamp.firstMatch(text);
  if (match == null) return null;
  int part(int i) => int.parse(match[i] ?? '0');
  final month = part(2), day = part(3);
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > DateTime.utc(part(1), month + 1, 0).day ||
      part(4) > 23 ||
      part(5) > 59 ||
      part(6) > 59 ||
      part(7) > 23 ||
      part(8) > 59) {
    return null;
  }
  return DateTime.tryParse(text)?.toLocal();
}
