import 'package:flutter/material.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../shared/account_avatar.dart';
import '../../shared/harkai_wordmark.dart';

class MapLocationHeader extends StatelessWidget {
  final Account? account;
  final String? district, province;
  final bool hasPosition;
  final VoidCallback? onExplore, onHelp, onProfile;

  const MapLocationHeader({
    super.key,
    this.account,
    this.district,
    this.province,
    required this.hasPosition,
    this.onExplore,
    this.onHelp,
    this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final locality = district == null
        ? hasPosition
              ? 'Ubicación actual'
              : 'Explorar zona'
        : province == null || district == province
        ? district!
        : '$district, $province';
    final radius = BorderRadius.circular(12);
    return Material(
      color: navy,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onExplore,
                focusColor: Colors.white12,
                borderRadius: radius,
                child: Semantics(
                  button: onExplore != null,
                  label: 'Cambiar distrito',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 36,
                          height: 36,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const HarkaiWordmark(size: 20),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      locality,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: brandMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  if (onExplore != null)
                                    const Icon(
                                      Icons.expand_more_rounded,
                                      size: 16,
                                      color: brandMuted,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Ayuda',
              onPressed: onHelp,
              style: IconButton.styleFrom(
                foregroundColor: brandText,
                backgroundColor: const Color(0xff142f3c),
                highlightColor: Colors.white12,
              ),
              icon: const Icon(Icons.help_outline_rounded, size: 20),
            ),
            IconButton(
              tooltip: 'Mi cuenta',
              onPressed: onProfile,
              icon: AccountAvatar(account: account, radius: 16),
            ),
          ],
        ),
      ),
    );
  }
}
