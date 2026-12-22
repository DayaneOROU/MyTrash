import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.extraSections = const []});

  final List<Widget> extraSections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ProfileScreen')),
      body: ListView(
        children: [
          const SizedBox(height: 120, child: Center(child: Text('ProfileScreen'))),
          ...extraSections,
        ],
      ),
    );
  }
}
