import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import 'collector_detail_screen.dart';
import 'collector_form_screen.dart';
import 'collectors_provider.dart';
import 'collectors_service.dart';
import 'widgets/collector_tile.dart';

class AdminCollectorsScreen extends StatelessWidget {
  const AdminCollectorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => CollectorsProvider(
        CollectorsService(context.read<ApiClient>()),
      )..load(),
      child: const _CollectorsView(),
    );
  }
}

class _CollectorsView extends StatelessWidget {
  const _CollectorsView();

  Future<void> _open(BuildContext context, Widget screen) async {
    final provider = context.read<CollectorsProvider>();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await provider.load(showLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollectorsProvider>();
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        shape: const StadiumBorder(),
        onPressed: () => _open(context, const CollectorFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: theme.colorScheme.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Éboueurs',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: provider.search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un éboueur…',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      isDense: true,
                      border: border,
                      enabledBorder: border,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (label, value) in const [
                        ('Tous', null),
                        ('Actifs', true),
                        ('Désactivés', false),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: provider.isActive == value,
                          onSelected: (_) => provider.filter(value),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _content(context, provider)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CollectorsProvider provider) {
    if (provider.state == LoadState.loading) return LoadingView();
    if (provider.state == LoadState.error) {
      return ErrorView(provider.error ?? 'Erreur', onRetry: provider.load);
    }
    return RefreshIndicator(
      onRefresh: () => provider.load(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        children: [
          if (provider.items.isEmpty)
            SizedBox(height: 240, child: EmptyView('Aucun éboueur')),
          for (final user in provider.items)
            CollectorTile(
              user,
              onTap: () => _open(context, CollectorDetailScreen(user.id)),
            ),
          if (provider.error != null)
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (provider.hasNextPage)
            TextButton(
              onPressed: provider.loadingMore ? null : provider.loadMore,
              child: const Text('Charger plus'),
            ),
        ],
      ),
    );
  }
}
