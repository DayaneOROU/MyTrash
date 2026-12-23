import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/sector_change_request.dart';
import 'collector_service.dart';
import 'sector_change_provider.dart';

class SectorChangeScreen extends StatelessWidget {
  const SectorChangeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          SectorChangeProvider(CollectorService(context.read<ApiClient>()))
            ..load(),
      child: const _SectorChangeView(),
    );
  }
}

class _SectorChangeView extends StatelessWidget {
  const _SectorChangeView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SectorChangeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Changement de secteur')),
      body: switch (provider.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(provider.error!, onRetry: provider.load),
        LoadState.ready => _content(context, provider),
      },
    );
  }

  Widget _content(BuildContext context, SectorChangeProvider provider) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: provider.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (provider.hasPending)
              Card(
                color: theme.colorScheme.secondaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.hourglass_top),
                  title: Text('Demande en attente'),
                ),
              )
            else
              const _RequestForm(),
            const SizedBox(height: 8),
            Text(
              'Si la demande est acceptée, reconnectez-vous.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            Text('Historique', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (provider.requests.isEmpty)
              const EmptyView('Aucune demande de changement'),
            for (final request in provider.requests)
              _RequestTile(request: request),
            if (provider.meta?.hasNextPage ?? false)
              TextButton(
                onPressed: provider.loadingMore
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final failure = await provider.loadMore();
                        if (failure != null) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(failure)),
                          );
                        }
                      },
                child: const Text('Charger plus'),
              ),
          ],
        ),
      ),
    );
  }
}

class _RequestForm extends StatefulWidget {
  const _RequestForm();

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  final _reason = TextEditingController();
  int? _sectorId;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final provider = context.read<SectorChangeProvider>();
    if (provider.sending || _sectorId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = await provider.send(_sectorId!, _reason.text);
    if (message.isNotEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SectorChangeProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _sectorId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Nouveau secteur'),
          items: [
            for (final sector in provider.sectors)
              DropdownMenuItem(
                value: sector.id,
                child: Text('${sector.name} (${sector.code})'),
              ),
          ],
          onChanged: (value) => setState(() => _sectorId = value),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _reason,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Motif (facultatif)'),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _sectorId == null || provider.sending ? null : _send,
          child: const Text('Envoyer la demande'),
        ),
      ],
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request});

  final SectorChangeRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final from = request.fromSector?.name ?? '?';
    final to = request.toSector?.name ?? '?';
    final reason = request.reason;
    final note = request.decisionNote;
    final decidedAt = request.decidedAt;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$from → $to', style: theme.textTheme.titleMedium),
            Text(request.status.label),
            if (reason != null) Text('Motif : $reason'),
            if (note != null) Text('Note : $note'),
            if (decidedAt != null)
              Text('Décision le ${formatDateTime(decidedAt)}'),
          ],
        ),
      ),
    );
  }
}
