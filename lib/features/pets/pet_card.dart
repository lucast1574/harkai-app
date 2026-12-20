import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../shared/directory_photo.dart';

class PetCard extends StatelessWidget {
  final Incident incident;
  final LatLng origin;
  final VoidCallback onOpen;
  const PetCard({
    super.key,
    required this.incident,
    required this.origin,
    required this.onOpen,
  });
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = incident.mediaId;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        focusColor: colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (photo != null && photo.isNotEmpty) ...[
                DirectoryPhoto(
                  url: '${ApiClient.baseUrl}/v1/media/$photo',
                  width: double.infinity,
                  height: 168,
                  fallback: Icons.pets_outlined,
                  label: 'Foto del aviso de mascota',
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          incident.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          incident.status == 'resolved'
                              ? 'Caso resuelto'
                              : incident.verificationLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${incident.district ?? incident.city ?? 'Ver ubicación'} · A ${nearbyDistanceLabel(const Distance()(origin, LatLng(incident.latitude, incident.longitude)))}',
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
