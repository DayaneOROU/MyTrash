import 'package:material_ui/material_ui.dart';

import '../../core/location/device_location.dart';

// Provisoire : pas encore de carte, on confirme la position GPS courante.
Future<GeoPoint?> pickLocation(BuildContext context, {GeoPoint? initial}) async {
  final current = await currentPosition();
  if (!context.mounted) return initial;

  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Choisir la position'),
      content: Text(
        current == null
            ? 'Localisation indisponible ou permission refusée.'
            : 'Position actuelle : ${current.latitude.toStringAsFixed(5)}, '
                '${current.longitude.toStringAsFixed(5)}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Annuler'),
        ),
        if (current != null)
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Utiliser'),
          ),
      ],
    ),
  );

  if (accepted != true) return initial;
  return current;
}
