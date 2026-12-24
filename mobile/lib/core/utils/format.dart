String _two(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime value) =>
    '${_two(value.day)}/${_two(value.month)}/${value.year}';

String formatDateTime(DateTime value) =>
    '${formatDate(value)} ${_two(value.hour)}:${_two(value.minute)}';

String formatTime(DateTime value) => '${_two(value.hour)}:${_two(value.minute)}';

String formatDistance(int meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
  return '${meters.round()} m';
}

String formatAgo(DateTime value, {DateTime? now}) {
  final delta = (now ?? DateTime.now()).difference(value);
  if (delta.isNegative || delta.inMinutes < 1) return "à l'instant";
  if (delta.inMinutes < 60) return 'il y a ${delta.inMinutes} min';
  if (delta.inHours < 24) return 'il y a ${delta.inHours} h';
  if (delta.inDays < 7) return 'il y a ${delta.inDays} j';
  if (delta.inDays < 30) return 'il y a ${delta.inDays ~/ 7} sem.';
  return 'il y a ${delta.inDays ~/ 30} mois';
}
