import 'package:material_ui/material_ui.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key, this.forced = false});

  final bool forced;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ChangePasswordScreen'),
        automaticallyImplyLeading: !forced,
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ChangePasswordScreen'),
            if (forced) const Text('Changement obligatoire'),
          ],
        ),
      ),
    );
  }
}
