import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/location/device_location.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../features/map/location_picker.dart';
import '../../providers/auth_provider.dart';
import 'household_service.dart';

class HouseholdLocationScreen extends StatefulWidget {
  const HouseholdLocationScreen({super.key});

  @override
  State<HouseholdLocationScreen> createState() =>
      _HouseholdLocationScreenState();
}

class _HouseholdLocationScreenState extends State<HouseholdLocationScreen> {
  GeoPoint? _selection;
  bool _locating = false;
  bool _saving = false;
  String? _error;

  GeoPoint? get _savedLocation {
    final user = context.read<AuthProvider>().user;
    final latitude = user?.latitude;
    final longitude = user?.longitude;
    if (latitude == null || longitude == null) return null;
    return (latitude: latitude, longitude: longitude);
  }

  bool _isValid(GeoPoint point) =>
      point.latitude.isFinite &&
      point.longitude.isFinite &&
      point.latitude >= -90 &&
      point.latitude <= 90 &&
      point.longitude >= -180 &&
      point.longitude <= 180;

  String _formatPoint(GeoPoint point) =>
      '${point.latitude.toStringAsFixed(5)}, '
      '${point.longitude.toStringAsFixed(5)}';

  void _select(GeoPoint point) {
    if (!_isValid(point)) {
      setState(() => _error = 'La position sélectionnée n’est pas valide.');
      return;
    }
    setState(() {
      _selection = point;
      _error = null;
    });
  }

  Future<void> _useCurrentPosition() async {
    if (_locating || _saving) return;
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final point = await currentPosition();
      if (!mounted) return;
      if (point == null) {
        setState(() {
          _error =
              'Position indisponible. Vérifiez le GPS et les autorisations.';
        });
      } else {
        _select(point);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Impossible de récupérer votre position.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickOnMap() async {
    if (_locating || _saving) return;
    setState(() => _error = null);
    try {
      final point = await pickLocation(context, initial: _selection);
      if (!mounted || point == null) return;
      _select(point);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Impossible d’ouvrir le sélecteur de position.',
        );
      }
    }
  }

  Future<void> _save() async {
    final point = _selection;
    if (_saving || point == null || !_isValid(point)) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = HouseholdService(context.read<ApiClient>());
      final authProvider = context.read<AuthProvider>();
      await service.updateLocation(
        latitude: point.latitude,
        longitude: point.longitude,
      );
      await authProvider.refreshUser();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Votre domicile a été mis à jour.')),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Une erreur inattendue est survenue.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedLocation = _savedLocation;
    final theme = Theme.of(context);
    final busy = _locating || _saving;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon domicile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Position actuelle',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.home_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      savedLocation == null
                          ? 'Aucune position enregistrée'
                          : _formatPoint(savedLocation),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: busy ? null : _useCurrentPosition,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: const Text('Utiliser ma position actuelle'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : _pickOnMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Placer sur la carte'),
          ),
          const SizedBox(height: 24),
          Text(
            'Aperçu de la position choisie',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selection == null
                          ? 'Choisissez une position pour continuer.'
                          : _formatPoint(_selection!),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _selection == null || busy ? null : _save,
            child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }
}
