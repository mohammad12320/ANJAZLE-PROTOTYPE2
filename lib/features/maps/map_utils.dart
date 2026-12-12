import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Default camera target when nothing else is known (Dubai).
const LatLng kDefaultMapCenter = LatLng(25.2048, 55.2708);

class MapLinks {
  MapLinks._();

  /// Opens turn-by-turn directions in the Google Maps app (or browser).
  static Future<bool> directions(double lat, double lng) {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$lat,$lng',
      'travelmode': 'driving',
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Searches a free-text address on Google Maps.
  static Future<bool> search(String query) {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Shows a point on Google Maps.
  static Future<bool> pin(double lat, double lng) {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$lat,$lng',
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Smallest box containing every point (null when [points] is empty).
LatLngBounds? boundsOf(Iterable<LatLng> points) {
  double? minLat, maxLat, minLng, maxLng;
  for (final p in points) {
    minLat = minLat == null ? p.latitude : math.min(minLat, p.latitude);
    maxLat = maxLat == null ? p.latitude : math.max(maxLat, p.latitude);
    minLng = minLng == null ? p.longitude : math.min(minLng, p.longitude);
    maxLng = maxLng == null ? p.longitude : math.max(maxLng, p.longitude);
  }
  if (minLat == null || maxLat == null || minLng == null || maxLng == null) {
    return null;
  }
  return LatLngBounds(
    southwest: LatLng(minLat, minLng),
    northeast: LatLng(maxLat, maxLng),
  );
}

/// Moves the camera so all [points] are visible. Safe to call right after the
/// map is created (waits a moment for layout and never throws).
Future<void> fitCameraTo(
  GoogleMapController? controller,
  List<LatLng> points, {
  double padding = 90,
  double singlePointZoom = 15,
}) async {
  if (controller == null || points.isEmpty) return;
  try {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (points.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, singlePointZoom),
      );
      return;
    }
    final b = boundsOf(points);
    if (b == null) return;
    final same = b.southwest.latitude == b.northeast.latitude &&
        b.southwest.longitude == b.northeast.longitude;
    if (same) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(b.southwest, singlePointZoom),
      );
      return;
    }
    await controller.animateCamera(CameraUpdate.newLatLngBounds(b, padding));
  } catch (_) {
    // Map not laid out yet or disposed: ignore, the user can pan manually.
  }
}

bool isValidPoint(double lat, double lng) {
  if (lat.isNaN || lng.isNaN) return false;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
  // (0,0) is the "unset" placeholder used by older profiles.
  return !(lat == 0 && lng == 0);
}
