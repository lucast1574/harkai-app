import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'report_categories.dart';

/// Category shortcuts for creating a report from the main navigation.
class MapReportSheet extends StatelessWidget {
  const MapReportSheet({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Reportar',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Cerrar',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in mapReportTypes)
                SizedBox(
                  width:
                      constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(14) > 20
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 8) / 2,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, type),
                    icon: Icon(categoryVisual(type).icon, size: 18),
                    label: Text(
                      type == 'pet'
                          ? 'Mascota'
                          : categoryVisual(type).shortLabel,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, 'other'),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Describir lo que pasó'),
        ),
      ],
    ),
  );
}
