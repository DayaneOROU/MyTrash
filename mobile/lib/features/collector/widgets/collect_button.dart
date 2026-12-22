import 'package:material_ui/material_ui.dart';

class CollectButton extends StatelessWidget {
  const CollectButton({
    super.key,
    required this.reportId,
    required this.onChanged,
  });

  final int reportId;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onChanged,
      icon: const Icon(Icons.check_circle_outline),
      label: const Text('CollectButton'),
    );
  }
}
