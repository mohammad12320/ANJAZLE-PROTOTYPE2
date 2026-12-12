import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/ui/app_colors.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/widgets.dart';
import '../../data/models/service_catalog.dart';
import '../../data/repositories/provider_repository.dart';
import '../requests/create_request_screen.dart';
import 'map_style.dart';
import 'map_utils.dart';

/// Shows nearby technicians as pins. Swiping the cards at the bottom moves the
/// camera; tapping a pin jumps to its card.
class ProvidersMapScreen extends StatefulWidget {
  const ProvidersMapScreen({
    super.key,
    required this.providers,
    this.userLat,
    this.userLon,
    this.title = 'الفنيون القريبون',
  });

  final List<ProviderItem> providers;
  final double? userLat;
  final double? userLon;
  final String title;

  @override
  State<ProvidersMapScreen> createState() => _ProvidersMapScreenState();
}

class _ProvidersMapScreenState extends State<ProvidersMapScreen> {
  GoogleMapController? _ctrl;
  late final PageController _pages = PageController(viewportFraction: .9);
  late final List<ProviderItem> _items = widget.providers
      .where((p) => isValidPoint(p.location.latitude, p.location.longitude))
      .toList();
  int _selected = 0;

  bool get _hasUser => widget.userLat != null && widget.userLon != null;

  LatLng _posOf(ProviderItem p) =>
      LatLng(p.location.latitude, p.location.longitude);

  @override
  void dispose() {
    _pages.dispose();
    _ctrl?.dispose();
    super.dispose();
  }

  Set<Marker> _markers() {
    final out = <Marker>{};
    for (var i = 0; i < _items.length; i++) {
      final p = _items[i];
      out.add(
        Marker(
          markerId: MarkerId('p_${p.id}'),
          position: _posOf(p),
          zIndexInt: i == _selected ? 2 : 1,
          alpha: p.available ? 1 : .55,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            i == _selected
                ? BitmapDescriptor.hueRose
                : AppColors.markerHue(p.service),
          ),
          onTap: () {
            Haptic.tap();
            _pages.animateToPage(
              i,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
            );
          },
        ),
      );
    }
    return out;
  }

  Future<void> _focus(int i) async {
    if (i < 0 || i >= _items.length) return;
    setState(() => _selected = i);
    try {
      await _ctrl
          ?.animateCamera(CameraUpdate.newLatLngZoom(_posOf(_items[i]), 14.5));
    } catch (_) {}
  }

  void _fitAll() {
    final pts = <LatLng>[
      for (final p in _items) _posOf(p),
      if (_hasUser) LatLng(widget.userLat!, widget.userLon!),
    ];
    fitCameraTo(_ctrl, pts, padding: 110);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.of(context).padding.bottom;
    final start = _items.isNotEmpty
        ? _posOf(_items.first)
        : (_hasUser
            ? LatLng(widget.userLat!, widget.userLon!)
            : kDefaultMapCenter);

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: start, zoom: 12),
            style: dark ? kDarkMapStyle : null,
            markers: _markers(),
            myLocationEnabled: _hasUser,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            padding: EdgeInsets.only(bottom: 210 + bottom),
            onMapCreated: (c) {
              _ctrl = c;
              _fitAll();
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Pressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 10)
                        ],
                      ),
                      child: Icon(Icons.arrow_forward_rounded,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surface
                            .withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 10)
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            '${_items.length} على الخريطة',
                            style: TextStyle(
                              color: Theme.of(context).hintColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 14,
            bottom: 225 + bottom,
            child: Pressable(
              onTap: _fitAll,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 10)
                  ],
                ),
                child: Icon(Icons.zoom_out_map_rounded,
                    color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ),
          if (_items.isEmpty)
            const Positioned.fill(
              child: IgnorePointer(
                child: EmptyState(
                  emoji: '🗺️',
                  title: 'ما في فنيين بموقع محدد',
                  subtitle: 'جرّب توسيع نطاق البحث من القائمة.',
                ),
              ),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 12 + bottom,
              height: 190,
              child: PageView.builder(
                controller: _pages,
                itemCount: _items.length,
                onPageChanged: (i) {
                  Haptic.tap();
                  _focus(i);
                },
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _ProviderCard(
                    provider: _items[i],
                    selected: i == _selected,
                    onRequest: () {
                      Navigator.of(context).push(
                        SmoothPageRoute<void>(
                          builder: (_) =>
                              CreateRequestScreen(provider: _items[i]),
                        ),
                      );
                    },
                    onDirections: () async {
                      final p = _items[i];
                      final ok = await MapLinks.directions(
                        p.location.latitude,
                        p.location.longitude,
                      );
                      if (!ok && context.mounted) {
                        showAppSnack(context, 'تعذّر فتح تطبيق الخرائط',
                            error: true);
                      }
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.provider,
    required this.selected,
    required this.onRequest,
    required this.onDirections,
  });

  final ProviderItem provider;
  final bool selected;
  final VoidCallback onRequest;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cat = ServiceCatalog.all.firstWhere(
      (c) => c.id == provider.service,
      orElse: () => ServiceCatalog.all.first,
    );
    final dist = provider.distanceKm;
    return AnimatedScale(
      scale: selected ? 1 : .94,
      duration: const Duration(milliseconds: 250),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GradientBadge(
                  gradient: AppColors.serviceGradient(provider.service),
                  size: 48,
                  child: Text(cat.emoji, style: const TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cat.title,
                        style: TextStyle(
                            color: Theme.of(context).hintColor, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                if (provider.available)
                  const PulseDot(color: Color(0xFF2EB67D), size: 8)
                else
                  Icon(Icons.pause_circle_outline_rounded,
                      color: Theme.of(context).hintColor),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Chip(
                  icon: Icons.star_rounded,
                  color: AppColors.sun,
                  text: provider.ratingCount == 0
                      ? 'جديد'
                      : '${provider.rating.toStringAsFixed(1)} (${provider.ratingCount})',
                ),
                if (dist != null)
                  _Chip(
                    icon: Icons.near_me_rounded,
                    color: AppColors.sky,
                    text: '${dist.toStringAsFixed(1)} كم',
                  ),
                if (provider.city.isNotEmpty)
                  _Chip(
                      icon: Icons.location_city_rounded,
                      color: AppColors.violet,
                      text: provider.city),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    label: provider.available ? 'اطلب الآن' : 'غير متاح حالياً',
                    onPressed: provider.available ? onRequest : null,
                  ),
                ),
                const SizedBox(width: 10),
                Pressable(
                  onTap: onDirections,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Icons.directions_rounded, color: cs.primary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
