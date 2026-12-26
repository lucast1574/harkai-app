import '../../core/app_scope.dart';
import 'walking_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../help/support_place.dart';
import 'user_location_marker.dart';
import 'map_base_tiles.dart';
import '../business/business_point.dart';
import '../business/business_map_marker.dart';

class CommunityMap extends StatefulWidget {
  final LatLng center;
  final List<BusinessPoint> businesses;
  final ValueChanged<BusinessPoint>? onBusiness;
  final LatLng? target;
  final String? selectedId;
  final ValueChanged<SupportPlace>? onSupport;
  final LatLng? userPosition;
  final List<Incident> incidents;
  final List<SupportPlace> supportPlaces;
  final ValueChanged<Incident>? onReport;
  final ValueChanged<LatLng>? onPoint;
  final VoidCallback? onBackgroundTap;
  final void Function(MapCamera, bool)? onViewportChanged;
  final LatLng? focusPoint;
  final ValueChanged<LatLng>? onLongPressPoint;
  final bool fullScreen;
  final double initialZoom;
  final int focusRequest;
  final bool userPositionFresh;
  final double bottomObstruction, topObstruction;
  const CommunityMap({
    super.key,
    required this.center,
    this.businesses = const [],
    this.onBusiness,
    this.target,
    this.selectedId,
    this.onSupport,
    this.userPosition,
    this.incidents = const [],
    this.supportPlaces = const [],
    this.onReport,
    this.onPoint,
    this.onBackgroundTap,
    this.onViewportChanged,
    this.focusPoint,
    this.onLongPressPoint,
    this.fullScreen = false,
    this.initialZoom = 13.5,
    this.focusRequest = 0,
    this.userPositionFresh = true,
    this.bottomObstruction = 0,
    this.topObstruction = 0,
  });

  @override
  State<CommunityMap> createState() => _CommunityMapState();
}

class _CommunityMapState extends State<CommunityMap> {
  final MapController _controller = MapController();
  bool _ready = false;

  WalkingRoute? route;
  LatLng? requestedFrom;
  int request = 0;
  bool failed = false;

  Future<void> updateRoute() async {
    final from = widget.userPosition;
    final to = widget.target;
    final id = ++request;
    requestedFrom = from;
    route = null;
    failed = false;
    if (from == null || to == null || !widget.userPositionFresh) return;
    final api = context
        .getInheritedWidgetOfExactType<AppScope>()!
        .notifier!
        .api;
    try {
      final result = await WalkingRoute.load(api, from, to);
      if (!mounted || request != id) return;
      setState(() => route = result);
      focusTarget();
    } catch (_) {
      if (mounted && request == id) setState(() => failed = true);
    }
  }

  void focusTarget() {
    if (widget.target == null) return;
    if (widget.userPosition == null || !widget.userPositionFresh) {
      _controller.move(widget.target!, 16.5);
      return;
    }
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: [widget.userPosition!, ...?route?.points, widget.target!],
        padding: EdgeInsets.fromLTRB(
          48,
          widget.topObstruction + 24,
          48,
          widget.bottomObstruction + 88,
        ),
        maxZoom: 17,
      ),
    );
  }

  void focusOnUser() {
    _controller.move(
      widget.focusPoint ?? widget.userPosition ?? widget.center,
      16.5,
      offset: Offset(0, (widget.topObstruction - widget.bottomObstruction) / 2),
    );
  }

  bool needsRoute(CommunityMap oldWidget) {
    if (oldWidget.target != widget.target) return true;
    if (widget.target == null) return false;
    if (oldWidget.userPositionFresh != widget.userPositionFresh) return true;
    final origin = requestedFrom;
    final now = widget.userPosition;
    if (origin == null || now == null) return origin != now;
    return const Distance()(origin, now) >= 50;
  }

  @override
  void didUpdateWidget(covariant CommunityMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready && needsRoute(oldWidget)) {
      updateRoute();
      if (widget.target != null) {
        focusTarget();
        return;
      }
    }
    if (_ready && oldWidget.focusRequest != widget.focusRequest) {
      focusOnUser();
      return;
    }
    if (widget.target != null) return;
    if (_ready &&
        (oldWidget.center.latitude != widget.center.latitude ||
            oldWidget.center.longitude != widget.center.longitude)) {
      final zoom = _controller.camera.zoom;
      _controller.move(
        widget.center,
        zoom < 11 ? widget.initialZoom : zoom,
        offset: Offset(
          0,
          (widget.topObstruction - widget.bottomObstruction) / 2,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final map = FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: widget.center,
        initialZoom: widget.initialZoom,
        backgroundColor: dark
            ? const Color(0xff142f3c)
            : const Color(0xfff2efe9),
        maxZoom: 19,
        minZoom: widget.fullScreen ? 10 : null,
        onPositionChanged: widget.onViewportChanged,
        onMapReady: () {
          _ready = true;
          if (widget.target != null) {
            updateRoute();
            focusTarget();
          } else if (widget.focusRequest > 0) {
            focusOnUser();
          }
          widget.onViewportChanged?.call(_controller.camera, false);
        },
        onTap: (_, point) {
          if (widget.onPoint != null) {
            widget.onPoint!(point);
          } else {
            widget.onBackgroundTap?.call();
          }
        },
        onLongPress: widget.onLongPressPoint == null
            ? null
            : (_, point) => widget.onLongPressPoint!(point),
      ),
      children: [
        MapBaseTiles(dark: dark),
        if (!widget.fullScreen && widget.incidents.isNotEmpty)
          Opacity(
            opacity: 0.72,
            child: CircleLayer(
              circles: widget.incidents.map((i) {
                final visual = categoryVisual(i.type);
                return CircleMarker(
                  point: LatLng(i.latitude, i.longitude),
                  radius: 85,
                  useRadiusInMeter: true,
                  color: visual.color.withValues(alpha: 0.46),
                  borderStrokeWidth: 0,
                );
              }).toList(),
            ),
          ),
        if (route != null)
          PolylineLayer(
            polylines: [
              Polyline(
                points: route!.points,
                color: dark ? const Color(0xff51e5b5) : const Color(0xff00775f),
                strokeWidth: 6,
                borderColor: dark ? const Color(0xff08352f) : Colors.white,
                borderStrokeWidth: 3,
              ),
              Polyline(
                points: route!.points,
                color: dark ? const Color(0xff075346) : const Color(0xffbaffea),
                strokeWidth: 2.5,
                pattern: const StrokePattern.dotted(spacingFactor: 7),
              ),
            ],
          ),
        if (widget.target != null && widget.selectedId == null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.target!,
                width: 70,
                height: 70,
                child: const Icon(Icons.location_on, size: 64, color: green),
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (widget.onPoint != null)
              Marker(
                point: widget.center,
                width: 44,
                height: 44,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: green.withValues(alpha: 0.25),
                      border: Border.all(color: navy, width: 2.5),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on_rounded,
                        color: navy,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ...widget.businesses.map(
              (p) => Marker(
                point: LatLng(p.latitude, p.longitude),
                width: 44,
                height: 44,
                child: BusinessMapMarker(
                  name: p.name,
                  selected: widget.selectedId == p.id,
                  onTap: () => widget.onBusiness?.call(p),
                ),
              ),
            ),
            ...widget.supportPlaces.map(
              (p) => Marker(
                point: LatLng(p.latitude, p.longitude),
                width: 22,
                height: 22,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onSupport != null
                      ? () => widget.onSupport!(p)
                      : () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => SafeArea(
                            child: SingleChildScrollView(
                              child: SupportPlaceDetails(place: p),
                            ),
                          ),
                        ),
                  child: Tooltip(
                    message: p.name,
                    child: Center(
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: p.markerColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.4),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Icon(p.kindIcon, color: Colors.white, size: 10),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ...widget.incidents.map((i) {
              final visual = categoryVisual(i.type);
              return Marker(
                point: LatLng(i.latitude, i.longitude),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: widget.onReport == null
                      ? null
                      : () => widget.onReport!(i),
                  behavior: HitTestBehavior.opaque,
                  child: Tooltip(
                    message: '${visual.shortLabel} · ${i.verificationLabel}',
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: widget.selectedId == i.id ? 38 : 32,
                          height: widget.selectedId == i.id ? 38 : 32,
                          decoration: BoxDecoration(
                            color: visual.color,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(10),
                              topRight: Radius.circular(10),
                              bottomLeft: Radius.circular(3),
                              bottomRight: Radius.circular(10),
                            ),
                            border: Border.all(color: brandText, width: 1.5),
                          ),
                          child: Center(
                            child: CategoryGlyph(
                              type: i.type,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                        ),
                        if (i.verified)
                          Positioned(
                            right: 1,
                            bottom: 1,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: green,
                                shape: BoxShape.circle,
                                border: Border.all(color: navy, width: 1.4),
                              ),
                              child: const Icon(
                                Icons.check,
                                size: 9,
                                color: navy,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (widget.userPosition != null)
              Marker(
                point: widget.userPosition!,
                width: 108,
                height: 108,
                child: UserLocationMarker(fresh: widget.userPositionFresh),
              ),
          ],
        ),
        if (widget.target != null && widget.fullScreen)
          Positioned(
            left: 12,
            bottom: widget.bottomObstruction + 34,
            child: IgnorePointer(
              child: Material(
                color: navy,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    route?.label ??
                        (failed
                            ? 'Ruta a pie no disponible'
                            : !widget.userPositionFresh ||
                                  widget.userPosition == null
                            ? 'Actualiza tu ubicación para ver la ruta'
                            : 'Calculando ruta…'),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 8,
          bottom: widget.bottomObstruction + 6,
          child: GestureDetector(
            onTap: () =>
                launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: navy.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Mapora · © OpenStreetMap',
                style: TextStyle(fontSize: 10, color: Color(0xffe3eaf0)),
              ),
            ),
          ),
        ),
      ],
    );

    if (widget.fullScreen) return map;
    return ClipRRect(borderRadius: BorderRadius.circular(20), child: map);
  }
}
