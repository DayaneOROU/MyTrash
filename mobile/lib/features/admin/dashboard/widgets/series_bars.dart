import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../models/daily_report_point.dart';

const _months = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

const _height = 150.0;
const _top = 30.0;
const _axis = 28.0;

class SeriesBars extends StatefulWidget {
  const SeriesBars(this.points,
      {super.key, required this.days, required this.onDays});

  final List<DailyReportPoint> points;
  final int days;
  final ValueChanged<int>? onDays;

  @override
  State<SeriesBars> createState() => _SeriesBarsState();
}

class _SeriesBarsState extends State<SeriesBars> {
  int? _selected;

  String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.labelSmall;
    final points = widget.points;
    final selected = min(_selected ?? points.length - 1, points.length - 1);
    final current = points[selected];
    final step = max(1, (points.map((p) => p.total).fold(0, max) / 3).ceil());
    final highest = step * 3;
    final every = points.length > 7 ? 7 : 1;

    return Card(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Signalements des ${widget.days} derniers jours',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 7, label: Text('7 jours')),
                ButtonSegment(value: 30, label: Text('30 jours')),
              ],
              selected: {widget.days},
              onSelectionChanged: widget.onDays == null
                  ? null
                  : (s) => widget.onDays!(s.first),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                final slot = (box.maxWidth - _axis) / points.length;
                final bar = slot * 0.65;
                double h(int v) => _height * v / highest;
                return SizedBox(
                  height: _top + _height + 20,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = 0; i <= 3; i++) ...[
                        Positioned(
                          left: _axis,
                          right: 0,
                          top: _top + _height - h(step * i),
                          child: Container(
                              height: 1, color: scheme.outlineVariant),
                        ),
                        Positioned(
                          left: 0,
                          top: _top + _height - h(step * i) - 7,
                          child: Text('${step * i}', style: small),
                        ),
                      ],
                      for (var i = 0; i < points.length; i++) ...[
                        Positioned(
                          left: _axis + slot * i,
                          width: slot,
                          top: _top,
                          height: _height,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selected = i),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: bar,
                                height: h(points[i].total),
                                decoration: BoxDecoration(
                                  color: i == selected
                                      ? scheme.primary
                                      : scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if ((points.length - 1 - i) % every == 0)
                          Positioned(
                            left: _axis + slot * i + slot / 2 - 25,
                            width: 50,
                            top: _top + _height + 6,
                            child: Text(_date(points[i].date),
                                textAlign: TextAlign.center, style: small),
                          ),
                      ],
                      Positioned(
                        left: min(
                            max(0.0, _axis + slot * selected + slot / 2 - 35),
                            box.maxWidth - 70),
                        width: 70,
                        top: _top + _height - h(current.total) - 26,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('${current.total} sig.',
                              textAlign: TextAlign.center,
                              style:
                                  small?.copyWith(color: scheme.onPrimary)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              '${_date(current.date)} : ${current.pending} en attente, '
              '${current.collected} ramassés, ${current.cancelled} annulés',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
