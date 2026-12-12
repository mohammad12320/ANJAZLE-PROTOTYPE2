import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/ui/app_colors.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/widgets.dart';
import '../../core/utils/location_helper.dart';
import 'map_style.dart';
import 'map_utils.dart';

class PickedLocation {
  final double lat;
  final double lng;
  final String? address;
  const PickedLocation({required this.lat, required this.lng, this.address});
}

/// Full-screen map where the customer drags the map under a fixed pin to
/// choose exactly where the technician should come.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initial});
  final LatLng? initial;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _ctrl;
  late LatLng _center = widget.initial ?? kDefaultMapCenter;
  bool _moving = false;
  bool _resolving = false;
  bool _myLocationOn = false;
  bool _locating = false;
  String? _address;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initial == null) {
      _goToMyLocation(silent: true);
    } else {
      _resolveAddress();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _goToMyLocation({bool silent = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final res = await LocationHelper.current();
    if (!mounted) return;
    setState(() => _locating = false);
    final pos = res.position;
    if (pos == null) {
      if (!silent) showAppSnack(context, res.message, error: true);
      _resolveAddress();
      return;
    }
    final target = LatLng(pos.latitude, pos.longitude);
    setState(() {
      _myLocationOn = true;
      _center = target;
    });
    try {
      await _ctrl?.animateCamera(CameraUpdate.newLatLngZoom(target, 16.5));
    } catch (_) {}
    _resolveAddress();
  }

  void _resolveAddress() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _resolving = true);
      final center = _center;
      final addr =
          await LocationHelper.addressFor(center.latitude, center.longitude);
      if (!mounted) return;
      // Ignore stale answers if the user already moved the map again.
      if (center.latitude != _center.latitude ||
          center.longitude != _center.longitude) {
        return;
      }
      setState(() {
        _address = addr;
        _resolving = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final bottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _center, zoom: 15.5),
            style: dark ? kDarkMapStyle : null,
            myLocationEnabled: _myLocationOn,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            padding: EdgeInsets.only(bottom: 190 + bottom),
            onMapCreated: (c) => _ctrl = c,
            onCameraMove: (pos) {
              _center = pos.target;
              if (!_moving) setState(() => _moving = true);
            },
            onCameraIdle: () {
              if (_moving) setState(() => _moving = false);
              _resolveAddress();
            },
          ),
          // Fixed pin in the middle of the map; lifts while dragging.
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 190 + bottom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      offset: Offset(0, _moving ? -.25 : 0),
                      child: const Icon(Icons.location_on_rounded,
                          size: 54, color: AppColors.pink),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: _moving ? 8 : 14,
                      height: _moving ? 3 : 5,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 54),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _RoundBtn(
                    icon: Icons.arrow_forward_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: cs.surface.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 10)
                        ],
                      ),
                      child: const Text(
                        'حرّك الخريطة لتحديد مكان الخدمة',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 14,
            bottom: 200 + bottom,
            child: _RoundBtn(
              icon: _locating
                  ? Icons.hourglass_top_rounded
                  : Icons.my_location_rounded,
              onTap: () => _goToMyLocation(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FadeSlideIn(
              offset: const Offset(0, 40),
              child: Container(
                padding: EdgeInsets.fromLTRB(18, 18, 18, 16 + bottom),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 18)
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const GradientBadge(
                          gradient: AppColors.sunrise,
                          size: 44,
                          radius: 14,
                          child: Icon(Icons.place_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: Text(
                              _resolving
                                  ? 'جاري تحديد العنوان…'
                                  : (_address ?? 'الموقع المحدد على الخريطة'),
                              key: ValueKey('${_resolving}_$_address'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, height: 1.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GradientButton(
                      label: 'تأكيد هذا الموقع',
                      icon: Icons.check_rounded,
                      onPressed: _moving
                          ? null
                          : () {
                              Haptic.success();
                              Navigator.of(context).pop(
                                PickedLocation(
                                  lat: _center.latitude,
                                  lng: _center.longitude,
                                  address: _address,
                                ),
                              );
                            },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: cs.surface,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
        ),
        child: Icon(icon, color: cs.primary),
      ),
    );
  }
}
