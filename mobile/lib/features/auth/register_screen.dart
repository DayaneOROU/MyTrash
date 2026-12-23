import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/location/device_location.dart';
import '../../providers/auth_provider.dart';
import 'widgets/position_step.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _address = TextEditingController();
  int _step = 0;
  GeoPoint? _position;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;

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

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (!_emailPattern.hasMatch(text)) return 'E-mail invalide';
    return null;
  }

  String? _validatePassword(String? value) {
    final text = value ?? '';
    final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(text);
    final hasDigit = RegExp(r'\d').hasMatch(text);
    if (text.length < 8 || !hasLetter || !hasDigit) {
      return '8 caractères minimum, avec lettres et chiffres';
    }
    return null;
  }

  void _clearErrorOnEdit(String _) {
    final auth = context.read<AuthProvider>();
    if (auth.error != null) auth.clearError();
  }

  void _backToInfo() {
    context.read<AuthProvider>().clearError();
    setState(() => _step = 0);
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      context.read<AuthProvider>().clearError();
      setState(() => _step = 1);
    }
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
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
        if (!didPop) _backToInfo();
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
                        auth.failure?.firstErrorFor('latitude') ??
                        auth.failure?.firstErrorFor('longitude') ??
                        auth.error,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _infoStep(AuthProvider auth) {
    final hasFieldError = auth.failure?.fieldErrors.isNotEmpty ?? false;

    return Form(
      key: _formKey,
      child: Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            maxLength: 255,
            textCapitalization: TextCapitalization.words,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'Nom',
              errorText: auth.failure?.firstErrorFor('name'),
            ),
            validator: _required,
          ),
          TextFormField(
            controller: _email,
            maxLength: 255,
            keyboardType: TextInputType.emailAddress,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'E-mail',
              errorText: auth.failure?.firstErrorFor('email'),
            ),
            validator: _validateEmail,
          ),
          TextFormField(
            controller: _phone,
            maxLength: 30,
            keyboardType: TextInputType.phone,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'Téléphone (facultatif)',
              errorText: auth.failure?.firstErrorFor('phone'),
            ),
          ),
          TextFormField(
            controller: _password,
            obscureText: _obscurePassword,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              errorText: auth.failure?.firstErrorFor('password'),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                tooltip: _obscurePassword
                    ? 'Afficher le mot de passe'
                    : 'Masquer le mot de passe',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: _validatePassword,
          ),
          TextFormField(
            controller: _confirmation,
            obscureText: _obscureConfirmation,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'Confirmation',
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmation = !_obscureConfirmation,
                ),
                tooltip: _obscureConfirmation
                    ? 'Afficher le mot de passe'
                    : 'Masquer le mot de passe',
                icon: Icon(
                  _obscureConfirmation
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) =>
                value == _password.text ? null : 'Les mots de passe diffèrent',
          ),
          TextFormField(
            controller: _address,
            maxLength: 255,
            onChanged: _clearErrorOnEdit,
            decoration: InputDecoration(
              labelText: 'Repère d’adresse (facultatif)',
              errorText: auth.failure?.firstErrorFor('address_note'),
            ),
          ),
          if (auth.error != null && !hasFieldError)
            Text(
              auth.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(onPressed: _next, child: const Text('Continuer')),
        ],
      ),
    );
  }
}
