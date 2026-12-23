import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/household.dart';
import 'household_detail_screen.dart';
import 'households_provider.dart';
import 'households_service.dart';

class AdminHouseholdsScreen extends StatefulWidget {
  const AdminHouseholdsScreen({super.key});

  @override
  State<AdminHouseholdsScreen> createState() => _AdminHouseholdsScreenState();
}

class _AdminHouseholdsScreenState extends State<AdminHouseholdsScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value, HouseholdsProvider provider) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      provider.load(search: value);
    });
  }

  Future<void> _refresh(HouseholdsProvider provider) {
    _searchDebounce?.cancel();
    return provider.load(search: _searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          HouseholdsProvider(HouseholdsService(context.read<ApiClient>()))
            ..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Ménages')),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => _onSearchChanged(
                      value,
                      context.read<HouseholdsProvider>(),
                    ),
                    textInputAction: TextInputAction.search,
                    maxLength: 100,
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: 'Rechercher un ménage',
                      hintText: 'Nom, téléphone ou e-mail',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged(
                                  '',
                                  context.read<HouseholdsProvider>(),
                                );
                              },
                              icon: const Icon(Icons.clear),
                            ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(
                  child: Consumer<HouseholdsProvider>(
                    builder: (context, provider, _) {
                      if (provider.state == LoadState.loading) {
                        return const LoadingView();
                      }
                      if (provider.state == LoadState.error) {
                        return ErrorView(
                          provider.error ??
                              'Impossible de charger les ménages.',
                          onRetry: () =>
                              provider.load(search: _searchController.text),
                        );
                      }
                      if (provider.households.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: () => _refresh(provider),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(
                                height: 260,
                                child: EmptyView('Aucun ménage'),
                              ),
                            ],
                          ),
                        );
                      }

                      final hasMore = provider.meta?.hasNextPage ?? false;
                      return RefreshIndicator(
                        onRefresh: () => _refresh(provider),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount:
                              provider.households.length + (hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == provider.households.length) {
                              return _LoadMoreButton(
                                loading: provider.isLoadingMore,
                                error: provider.error,
                                onPressed: provider.loadMore,
                              );
                            }
                            return _HouseholdTile(
                              household: provider.households[index],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HouseholdTile extends StatelessWidget {
  const _HouseholdTile({required this.household});

  final Household household;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = household.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: Text(initials.isEmpty ? '?' : initials),
        ),
        title: Text(
          household.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (household.phone != null && household.phone!.isNotEmpty)
                Text(household.phone!),
              Text(
                household.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (!household.isActive || household.pendingReportsCount > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (!household.isActive)
                      _InfoBadge(
                        label: 'Désactivé',
                        color: theme.colorScheme.error,
                      ),
                    if (household.pendingReportsCount > 0)
                      _InfoBadge(
                        label: '${household.pendingReportsCount} en attente',
                        color: theme.colorScheme.tertiary,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HouseholdDetailScreen(householdId: household.id),
          ),
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ),
    );
  }
}

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({
    required this.loading,
    required this.error,
    required this.onPressed,
  });

  final bool loading;
  final String? error;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (error != null) {
      return Column(
        children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: onPressed, child: const Text('Réessayer')),
        ],
      );
    }

    return Center(
      child: TextButton(
        onPressed: onPressed,
        child: const Text('Charger plus'),
      ),
    );
  }
}
