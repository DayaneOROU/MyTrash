import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/location/device_location.dart';
import 'widgets/position_step.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _address = TextEditingController();
  int _step = 0;
  GeoPoint? _position;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmation.dispose();
    _address.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _validateEmail(String? value) =>
      (value == null || !value.contains('@')) ? 'E-mail invalide' : null;

  String? _validatePassword(String? value) {
    final text = value ?? '';
    final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(text);
    final hasDigit = RegExp(r'\d').hasMatch(text);
    if (text.length < 8 || !hasLetter || !hasDigit) {
      return '8 caractères minimum, avec lettres et chiffres';
    }
    return null;
  }

  void _next() {
    if (_formKey.currentState!.validate()) {
      setState(() => _step = 1);
    }
  }

  Future<void> _register() async {
    final position = _position;
    if (position == null) return;
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);

    await auth.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      passwordConfirmation: _confirmation.text,
      latitude: position.latitude,
      longitude: position.longitude,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      addressNote: _address.text.trim().isEmpty ? null : _address.text.trim(),
    );

    if (auth.status == AuthStatus.signedIn) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    final fields = auth.failure?.fieldErrors.keys ?? const <String>[];
    if (mounted && fields.any((f) => f != 'latitude' && f != 'longitude')) {
      setState(() => _step = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_step == 0 ? 'Vos informations' : 'Votre position'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _step == 0
                ? _infoStep(auth)
                : PositionStep(
                    position: _position,
                    onChanged: (point) {
                      auth.clearError();
                      setState(() => _position = point);
                    },
                    onSubmit: _register,
                    busy: auth.busy,
                    error:
                        auth.failure?.firstErrorFor('latitude') ?? auth.error,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _infoStep(AuthProvider auth) {
    return Form(
      key: _formKey,
      child: Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nom'),
            validator: _required,
          ),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'E-mail',
              errorText: auth.failure?.firstErrorFor('email'),
            ),
            validator: _validateEmail,
          ),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Téléphone (facultatif)',
            ),
          ),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mot de passe'),
            validator: _validatePassword,
          ),
          TextFormField(
            controller: _confirmation,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirmation'),
            validator: (value) =>
                value == _password.text ? null : 'Les mots de passe diffèrent',
          ),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: 'Repère d’adresse (facultatif)',
            ),
          ),
          if (auth.error != null) Text(auth.error!),
          FilledButton(onPressed: _next, child: const Text('Continuer')),
        ],
      ),
    );
  }
}
