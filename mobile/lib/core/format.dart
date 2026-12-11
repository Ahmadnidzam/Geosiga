/// Calendar date as published (no timezone shift), or "-".
String fmtDate(Object? iso) {
  final d = '${iso ?? ''}';
  return d.length >= 10
      ? '${d.substring(8, 10)}/${d.substring(5, 7)}/${d.substring(0, 4)}'
      : '-';
}

/// Local time as dd/MM/yyyy HH:mm, or "-" when missing.
String fmtTime(Object? iso) {
  final t = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (t == null) return '-';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}';
}
