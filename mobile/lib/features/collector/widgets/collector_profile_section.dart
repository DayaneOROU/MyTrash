import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/format.dart';
import '../../../models/sector_change_request.dart';
import '../../../providers/auth_provider.dart';
import '../collector_service.dart';
import '../sector_change_screen.dart';

class CollectorProfileSection extends StatefulWidget {
  const CollectorProfileSection({super.key});

  @override
  State<CollectorProfileSection> createState() =>
      _CollectorProfileSectionState();
}

class _CollectorProfileSectionState extends State<CollectorProfileSection> {
  late Future<SectorChangeRequest?> _lastRequest = _load();

  Future<SectorChangeRequest?> _load() async {
    final service = CollectorService(context.read<ApiClient>());
    final result = await service.sectorRequests(1);
    return result.items.isEmpty ? null : result.items.first;
  }

  Future<void> _openSectorChange() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SectorChangeScreen()),
    );
    if (!mounted) return;
    setState(() {
      _lastRequest = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sector = context.watch<AuthProvider>().user?.sector;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mon secteur', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          sector == null ? 'Aucun secteur' : '${sector.name} (${sector.code})',
        ),
        FutureBuilder<SectorChangeRequest?>(
          future: _lastRequest,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Text('Chargement…');
            }
            if (snapshot.hasError) {
              return Row(
                children: [
                  const Expanded(
                    child: Text('Dernière demande indisponible'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _lastRequest = _load()),
                    child: const Text('Réessayer'),
                  ),
                ],
              );
            }
            final request = snapshot.data;
            if (request == null) return const SizedBox.shrink();
            final date = request.createdAt;
            return Text(
              'Dernière demande : ${request.status.label}'
              '${date == null ? '' : ' le ${formatDate(date)}'}',
            );
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _openSectorChange,
          child: const Text('Demander un changement de secteur'),
        ),
      ],
    );
  }
}
