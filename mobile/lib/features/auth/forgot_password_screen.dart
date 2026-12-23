import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'forgot_password_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  late final ForgotPasswordService _service = ForgotPasswordService(
    context.read<ApiClient>(),
  );

  int _step = 0;
  bool _busy = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _info;
  String? _error;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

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

  void _clearErrors(String _) {
    if (_error != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _error = null;
        _fieldErrors = {};
      });
    }
  }

  String? _firstError(String field) {
    final list = _fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    if (_busy || !_emailFormKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      final message = await _service.requestCode(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _info = message;
        _step = 1;
      });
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendCode() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;

    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      final message = await _service.requestCode(_email.text.trim());
      if (!mounted) return;
      setState(() => _info = message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Une erreur inattendue est survenue.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    FocusScope.of(context).unfocus();
    if (_busy || !_resetFormKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });

    try {
      final message = await _service.resetPassword(
        email: _email.text.trim(),
        code: _code.text.trim(),
        password: _password.text,
        passwordConfirmation: _confirmation.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(message)));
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
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _step = 0;
            _error = null;
            _fieldErrors = {};
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Mot de passe oublié')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _step == 0 ? _emailStep(colors) : _resetStep(colors),
          ),
        ),
      ),
    );
  }

  Widget _emailStep(ColorScheme colors) {
    return Form(
      key: _emailFormKey,
      child: Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Saisissez votre adresse e-mail pour recevoir un code à 6 chiffres.',
          ),
          TextFormField(
            controller: _email,
            enabled: !_busy,
            maxLength: 255,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            onChanged: _clearErrors,
            onFieldSubmitted: (_) => _sendCode(),
            decoration: InputDecoration(
              labelText: 'Adresse e-mail',
              prefixIcon: const Icon(Icons.alternate_email_rounded),
              errorText: _firstError('email'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            validator: _validateEmail,
          ),
          if (_error != null && _fieldErrors.isEmpty)
            Text(_error!, style: TextStyle(color: colors.error)),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _sendCode,
              child: Text(_busy ? 'Envoi…' : 'Envoyer le code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resetStep(ColorScheme colors) {
    return Form(
      key: _resetFormKey,
      child: Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_info != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _info!,
                style: TextStyle(color: colors.onPrimaryContainer),
              ),
            ),
          TextFormField(
            controller: _code,
            enabled: !_busy,
            maxLength: 6,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _clearErrors,
            decoration: InputDecoration(
              labelText: 'Code à 6 chiffres',
              prefixIcon: const Icon(Icons.pin_outlined),
              errorText: _firstError('code'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            validator: (value) =>
                (value == null || !RegExp(r'^\d{6}$').hasMatch(value.trim()))
                ? 'Saisissez les 6 chiffres du code.'
                : null,
          ),
          TextFormField(
            controller: _password,
            enabled: !_busy,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            onChanged: _clearErrors,
            decoration: InputDecoration(
              labelText: 'Nouveau mot de passe',
              prefixIcon: const Icon(Icons.lock_outline),
              errorText: _firstError('password'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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
            enabled: !_busy,
            obscureText: _obscureConfirmation,
            textInputAction: TextInputAction.done,
            onChanged: _clearErrors,
            onFieldSubmitted: (_) => _reset(),
            decoration: InputDecoration(
              labelText: 'Confirmation',
              prefixIcon: const Icon(Icons.lock_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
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
          if (_error != null && _fieldErrors.isEmpty)
            Text(_error!, style: TextStyle(color: colors.error)),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _reset,
              child: Text(_busy ? 'Réinitialisation…' : 'Réinitialiser'),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _resendCode,
            child: const Text('Renvoyer un code'),
          ),
        ],
      ),
    );
  }
}
