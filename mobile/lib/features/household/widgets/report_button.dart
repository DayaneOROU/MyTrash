import 'package:material_ui/material_ui.dart';

class ReportButton extends StatelessWidget {
  const ReportButton({
    super.key,
    required this.busy,
    required this.onConfirm,
  });

  final bool busy;
  final Future<bool> Function() onConfirm;

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Signaler une poubelle pleine ?'),
        content: const Text(
          'Les éboueurs seront informés de votre signalement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final succeeded = await onConfirm();
    if (!succeeded || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre signalement a été envoyé.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: busy ? null : () => _confirm(context),
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.delete_outline),
        label: Text(busy ? 'Envoi en cours…' : 'Poubelle pleine'),
      ),
    );
  }
}
