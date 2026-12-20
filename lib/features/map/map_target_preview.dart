import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'map_target.dart';
import '../reports/report_tile.dart' show reportRelativeTime;

class MapTargetPreview extends StatelessWidget {
  final MapTarget target;
  final VoidCallback onClose, onOpen;

  const MapTargetPreview({
    super.key,
    required this.target,
    required this.onClose,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incident = target.incident;
    final label = incident != null
        ? '${categoryVisual(incident.type).shortLabel} · ${reportRelativeTime(incident.createdAt)}'
        : target.support != null
        ? 'Lugar de ayuda'
        : 'Negocio';
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 4, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
                IconButton(
                  tooltip: 'Cerrar ficha',
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            Text(
              target.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (incident != null)
                  Text(
                    incident.verificationLabel,
                    style: theme.textTheme.bodySmall,
                  ),
                TextButton(
                  onPressed: onOpen,
                  child: Text(incident == null ? 'Ver detalle' : 'Ver reporte'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
