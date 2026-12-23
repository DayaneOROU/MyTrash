import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class TemporaryPasswordDialog extends StatelessWidget {
  const TemporaryPasswordDialog(this.password, {super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Mot de passe provisoire'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(password,
                style: Theme.of(context).textTheme.headlineMedium),
            TextButton.icon(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: password)),
              icon: const Icon(Icons.copy),
              label: const Text('Copier'),
            ),
            const Text(
                'Il ne sera plus affiché. Transmettez-le à l’éboueur.'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('J’ai noté le mot de passe'),
          ),
        ],
      ),
    );
  }
}
