import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../providers/auth_provider.dart';
import 'collectors_service.dart';
import 'widgets/temporary_password_dialog.dart';

class CollectorFormScreen extends StatefulWidget {
  const CollectorFormScreen({super.key});

  @override
  State<CollectorFormScreen> createState() => _CollectorFormScreenState();
}

class _CollectorFormScreenState extends State<CollectorFormScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Map<String, String?> _errors = {};
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    setState(() {
      _errors = {
        if (name.isEmpty) 'name': 'Le nom est obligatoire.',
        if (email.isEmpty) 'email': 'L’e-mail est obligatoire.',
      };
    });
    if (_errors.isNotEmpty) return;

    setState(() => _busy = true);
    try {
      final result = await CollectorsService(context.read<ApiClient>())
          .create(name: name, email: email, phone: _phone.text.trim());
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => TemporaryPasswordDialog(result.temporaryPassword),
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors = {
          for (final field in ['name', 'email', 'phone'])
            field: e.firstErrorFor(field),
        };
      });
      if (_errors.values.every((v) => v == null)) _show(e.message);
    } catch (_) {
      if (mounted) _show('Une erreur inattendue est survenue.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _field(
    String label,
    String key,
    TextEditingController controller,
    String hint, [
    TextInputType? keyboard,
  ]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            decoration: InputDecoration(
              hintText: hint,
              errorText: _errors[key],
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sector = context.watch<AuthProvider>().user?.sector?.name ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Créer un éboueur')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  _field('Nom complet', 'name', _name, 'Koffi Agbodjan'),
                  _field('Adresse e-mail', 'email', _email,
                      'koffi.agbodjan@mytrash.bj', TextInputType.emailAddress),
                  _field('Téléphone (facultatif)', 'phone', _phone,
                      '+229 01 97 00 00 00', TextInputType.phone),
                  const Text('Secteur'),
                  const SizedBox(height: 6),
                  _box(Text('Secteur : $sector')),
                  const SizedBox(height: 12),
                  _box(const Row(
                    children: [
                      Icon(Icons.info_outline, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            'Un mot de passe provisoire s’affichera à transmettre à l’éboueur.'),
                      ),
                    ],
                  )),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: const Text('Créer le compte'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
