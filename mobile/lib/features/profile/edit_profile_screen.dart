import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import 'profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressNoteController = TextEditingController();
  bool _isSaving = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameController.text = user?.name ?? '';
    _phoneController.text = user?.phone ?? '';
    _addressNoteController.text = user?.addressNote ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressNoteController.dispose();
    super.dispose();
  }

  String? _firstError(String field) {
    final list = _fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  void _clearErrors(String _) {
    if (_error != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _error = null;
        _fieldErrors = {};
      });
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final service = ProfileService(context.read<ApiClient>());
    final isHousehold = auth.user?.role == UserRole.household;
    final phone = _phoneController.text.trim();
    final addressNote = _addressNoteController.text.trim();

    setState(() {
      _isSaving = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      await service.update(
        name: _nameController.text.trim(),
        phone: phone.isEmpty ? null : phone,
        addressNote: isHousehold && addressNote.isNotEmpty ? addressNote : null,
        includeAddressNote: isHousehold,
      );
      await auth.refreshUser();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil mis à jour.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Une erreur inattendue est survenue.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              enabled: !_isSaving,
              maxLength: 255,
              textCapitalization: TextCapitalization.words,
              onChanged: _clearErrors,
              decoration: InputDecoration(
                labelText: 'Nom',
                prefixIcon: const Icon(Icons.person_outline),
                errorText: _firstError('name'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Saisissez votre nom.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              enabled: !_isSaving,
              maxLength: 30,
              keyboardType: TextInputType.phone,
              onChanged: _clearErrors,
              decoration: InputDecoration(
                labelText: 'Téléphone',
                prefixIcon: const Icon(Icons.phone_outlined),
                errorText: _firstError('phone'),
                border: const OutlineInputBorder(),
              ),
            ),
            if (user?.role == UserRole.household) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressNoteController,
                enabled: !_isSaving,
                maxLength: 255,
                maxLines: 3,
                onChanged: _clearErrors,
                decoration: InputDecoration(
                  labelText: "Repère d'adresse",
                  prefixIcon: const Icon(Icons.notes_outlined),
                  alignLabelWithHint: true,
                  errorText: _firstError('address_note'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            if (_error != null && _fieldErrors.isEmpty) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isSaving ? 'Enregistrement…' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
