String _two(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime value) =>
    '${_two(value.day)}/${_two(value.month)}/${value.year}';

String formatDateTime(DateTime value) =>
    '${formatDate(value)} ${_two(value.hour)}:${_two(value.minute)}';
