import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../collector_service.dart';

class CollectButton extends StatefulWidget {
  const CollectButton({
    super.key,
    required this.reportId,
    required this.onChanged,
    this.compact = false,
  });

  final int reportId;
  final VoidCallback onChanged;
  final bool compact;

  @override
  State<CollectButton> createState() => _CollectButtonState();
}

class _CollectButtonState extends State<CollectButton> {
  bool _busy = false;

  Future<void> _collect() async {
    if (_busy) return;
    setState(() => _busy = true);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer le ramassage ?'),
        content: const Text('Cette poubelle sera marquée comme ramassée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final service = CollectorService(context.read<ApiClient>());
    String message;
    var changed = false;

    try {
      await service.collect(widget.reportId);
      message = 'Ramassage confirmé';
      changed = true;
    } on ApiException catch (e) {
      message = e.statusCode == 409 ? 'Déjà ramassé' : e.message;
      changed = e.statusCode == 409 || e.statusCode == 404;
    } catch (_) {
      message = 'Une erreur inattendue est survenue.';
    }

    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (!changed && mounted) setState(() => _busy = false);
    if (changed) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        onPressed: _busy ? null : _collect,
        child: const Text('Ramassé'),
      );
    }
    return FilledButton(
      onPressed: _busy ? null : _collect,
      child: const Text('Ramassé'),
    );
  }
}
