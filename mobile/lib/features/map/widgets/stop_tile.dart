import 'package:material_ui/material_ui.dart';

import '../../../models/route_step.dart';
import '../../collector/widgets/collect_button.dart';

class StopTile extends StatelessWidget {
  const StopTile({super.key, required this.step, required this.onChanged});

  final RouteStep step;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: CircleAvatar(child: Text('${step.step}')),
          title: Text(step.household?.name ?? 'Ménage'),
          subtitle: Text('${step.distanceFromPreviousM} m'),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CollectButton(reportId: step.id, onChanged: onChanged),
          ),
        ),
      ],
    );
  }
}
