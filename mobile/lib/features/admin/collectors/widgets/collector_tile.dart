import 'package:material_ui/material_ui.dart';

import '../../../../models/admin_user.dart';

class CollectorTile extends StatelessWidget {
  const CollectorTile(this.user, {super.key, required this.onTap});

  final AdminUser user;
  final VoidCallback onTap;

  String get _initials => user.name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final active = user.isActive;
    final pill = active ? scheme.primary : scheme.onSurfaceVariant;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    active ? scheme.primary : scheme.surfaceContainerHighest,
                foregroundColor:
                    active ? scheme.onPrimary : scheme.onSurfaceVariant,
                child: Text(_initials),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        style: text.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    Text(user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall),
                    if (user.mustChangePassword)
                      Text('Mot de passe provisoire',
                          style:
                              text.labelSmall?.copyWith(color: scheme.tertiary)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: active
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 7, color: pill),
                    const SizedBox(width: 5),
                    Text(active ? 'Actif' : 'Désactivé',
                        style: text.labelSmall?.copyWith(color: pill)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
