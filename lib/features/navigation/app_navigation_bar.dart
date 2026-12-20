import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'app_destinations.dart';

class AppNavigationBar extends StatelessWidget {
  final int section;
  final ValueChanged<int> onSelect;
  final VoidCallback onReport;

  const AppNavigationBar({
    super.key,
    required this.section,
    required this.onSelect,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          child: Row(
            children: [
              for (final destination in [0, 1, null, 2, 4])
                Expanded(
                  flex: destination == 1 ? 12 : 10,
                  child: _Destination(
                    icon: destination == null
                        ? Icons.edit_outlined
                        : AppDestinations.entries[destination].$1,
                    label: switch (destination) {
                      null => 'Reportar',
                      0 => 'Mapa',
                      _ => AppDestinations.entries[destination].$2,
                    },
                    selected:
                        destination == section ||
                        (destination == 1 && section == 6),
                    report: destination == null,
                    onTap: destination == null
                        ? onReport
                        : () => onSelect(destination),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected, report;
  final VoidCallback onTap;

  const _Destination({
    required this.icon,
    required this.label,
    required this.selected,
    required this.report,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected || report
        ? colors.primary
        : colors.onSurfaceVariant;
    final radius = BorderRadius.circular(10);
    return Semantics(
      button: true,
      selected: report ? null : selected,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? colors.primaryContainer : null,
          borderRadius: radius,
        ),
        child: InkWell(
          onTap: onTap,
          focusColor: colors.primary.withValues(alpha: .16),
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: report ? green : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: report ? navy : foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(color: foreground, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
