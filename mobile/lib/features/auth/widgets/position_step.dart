import 'package:material_ui/material_ui.dart';

import '../../../core/location/device_location.dart';
import '../../map/location_picker.dart';

class PositionStep extends StatefulWidget {
  final GeoPoint? position;
  final ValueChanged<GeoPoint> onChanged;
  final VoidCallback onSubmit;
  final bool busy;
  final String? error;

  const PositionStep({
    super.key,
    required this.position,
    required this.onChanged,
    required this.onSubmit,
    required this.busy,
    this.error,
  });

  @override
  State<PositionStep> createState() => _PositionStepState();
}

class _PositionStepState extends State<PositionStep> {
  bool _locating = false;
  String? _message;

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _message = null;
    });
    final point = await currentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (point == null) {
        _message = 'Activez la localisation et autorisez l’application.';
      }
    });
    if (point != null) widget.onChanged(point);
  }

  Future<void> _pickOnMap() async {
    final point = await pickLocation(context, initial: widget.position);
    if (point != null && mounted) {
      setState(() => _message = null);
      widget.onChanged(point);
    }
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.position;
    final blocked = widget.busy || _locating;
    final error = _message ?? widget.error;

    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Votre position détermine votre secteur et permet à l’éboueur '
          'de vous trouver.',
        ),
        OutlinedButton.icon(
          onPressed: blocked ? null : _useGps,
          icon: const Icon(Icons.my_location),
          label: Text(_locating ? 'Localisation…' : 'Utiliser ma position'),
        ),
        OutlinedButton.icon(
          onPressed: blocked ? null : _pickOnMap,
          icon: const Icon(Icons.map),
          label: const Text('Placer sur la carte'),
        ),
        if (position != null)
          Text(
            'Position : ${position.latitude.toStringAsFixed(5)}, '
            '${position.longitude.toStringAsFixed(5)}',
          ),
        if (error != null)
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        FilledButton(
          onPressed: blocked || position == null ? null : widget.onSubmit,
          child: Text(widget.busy ? 'Création…' : 'Créer mon compte'),
        ),
      ],
    );
  }
}
