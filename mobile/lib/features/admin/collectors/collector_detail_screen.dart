import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/admin_user.dart';
import '../../../providers/auth_provider.dart';
import 'collectors_service.dart';
import 'widgets/temporary_password_dialog.dart';

class CollectorDetailScreen extends StatefulWidget {
  const CollectorDetailScreen(this.id, {super.key});

  final int id;

  @override
  State<CollectorDetailScreen> createState() => _CollectorDetailScreenState();
}

class _CollectorDetailScreenState extends State<CollectorDetailScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _service = CollectorsService(context.read<ApiClient>());
  AdminUser? _user;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  Future<void> _run(Future<void> Function() action, {bool reload = true}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (reload) {
        final user = await _service.find(widget.id);
        if (mounted) setState(() => _user = user);
      }
    } on ApiException catch (e) {
      _fail(e.message, leave: e.isForbidden);
    } catch (_) {
      _fail('Une erreur inattendue est survenue.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _fail(String message, {bool leave = false}) {
    if (!mounted) return;
    _error = message;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    if (leave) Navigator.of(context).pop();
  }

  Future<bool> _confirm(String question, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _toggle(AdminUser user) async {
    final action = user.isActive ? 'Désactiver' : 'Réactiver';
    if (!await _confirm('$action le compte de ${user.name} ?', action)) return;
    await _run(() => _service.setActive(user.id, !user.isActive));
  }

  Future<void> _reset(AdminUser user) async {
    if (!await _confirm(
        'Réinitialiser le mot de passe de ${user.name} ?', 'Réinitialiser')) {
      return;
    }
    await _run(() async {
      final result = await _service.resetPassword(user.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => TemporaryPasswordDialog(result.temporaryPassword),
      );
    });
  }

  Future<void> _delete(AdminUser user) async {
    if (!await _confirm(
        'Supprimer définitivement le compte de ${user.name} ?', 'Supprimer')) {
      return;
    }
    await _run(() async {
      await _service.delete(user.id);
      if (mounted) Navigator.of(context).pop();
    }, reload: false);
  }

  Future<void> _edit(AdminUser user) async {
    var name = user.name;
    var phone = user.phone ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Modifier'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                onChanged: (v) => name = v,
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Le nom est obligatoire.'
                        : null,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              TextFormField(
                initialValue: phone,
                onChanged: (v) => phone = v,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.pop(dialog, true);
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() => _service.update(
      user.id,
      name: name.trim(),
      phone: phone.trim().isEmpty ? '' : phone.trim(),
    ));
  }

  Widget _card(Widget child) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _line(IconData icon, String value) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Icon(icon,
                size: 16, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(value)),
          ],
        ),
      );

  Widget _info(String label, String value) => _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail éboueur'),
        actions: [
          if (user != null) ...[
            IconButton(
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit),
              onPressed: _busy ? null : () => _edit(user),
            ),
            IconButton(
              tooltip: 'Supprimer',
              icon: Icon(Icons.delete,
                  color: Theme.of(context).colorScheme.error),
              onPressed: _busy ? null : () => _delete(user),
            ),
          ],
        ],
      ),
      body: SafeArea(child: _body(context, user)),
    );
  }

  Widget _body(BuildContext context, AdminUser? user) {
    if (user == null) {
      return _busy
          ? LoadingView()
          : ErrorView(_error ?? 'Erreur', onRetry: () => _run(() async {}));
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sector = context.watch<AuthProvider>().user?.sector?.name ?? '';
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _card(Column(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    child: Text(initials),
                  ),
                  const SizedBox(height: 10),
                  Text(user.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: user.isActive
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    label: Text(
                        '● ${user.isActive ? 'Actif' : 'Désactivé'} · Secteur $sector'),
                  ),
                  const Divider(height: 24),
                  _line(Icons.mail_outline, user.email),
                  _line(Icons.phone_outlined, user.phone ?? 'Non renseigné'),
                ],
              )),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _info('Dernière connexion',
                        user.lastLoginAt == null ? 'Jamais' : formatDateTime(user.lastLoginAt!)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _info('Créé le', user.createdAt == null ? '-' : formatDate(user.createdAt!)),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _reset(user),
                  child: const Text('Réinitialiser le mot de passe'),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _toggle(user),
                style: TextButton.styleFrom(
                  foregroundColor:
                      user.isActive ? scheme.error : scheme.primary,
                ),
                child: Text(user.isActive
                    ? 'Désactiver le compte'
                    : 'Réactiver le compte'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
