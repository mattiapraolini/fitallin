library time_format;

String fmt(int seconds){
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  return h > 0 ? '${_two(h)}:${_two(m)}:${_two(sec)}' : '${_two(m)}:${_two(sec)}';
}

String _two(int v) => v.toString().padLeft(2, '0');

String fmtDate(DateTime d) =>'${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String time(DateTime d) => '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';

String formatHhMm(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);

  if (h == 0 && m == 0) return '0 min';
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h e $m min';
}