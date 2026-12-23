import 'package:material_ui/material_ui.dart';

class StatCard extends StatelessWidget {
  const StatCard(this.label, this.value, this.icon,
      {super.key, this.color, this.dot = false});

  final String label;
  final int value;
  final IconData icon;
  final Color? color;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: Text.rich(
                      TextSpan(text: label, children: [
                        if (dot)
                          TextSpan(
                              text: ' ●',
                              style: TextStyle(color: accent)),
                      ]),
                      maxLines: 2,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('$value',
                style: theme.textTheme.headlineMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
