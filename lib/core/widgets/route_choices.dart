import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/dummy_restaurants.dart';
import '../../features/maps/directions.dart';
import 'top_toast.dart';

class RouteChoices extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback? onRoute;
  final String routeLabel;
  final Travel mode;
  final LatLng? origin;

  const RouteChoices({
    super.key,
    required this.restaurant,
    required this.onRoute,
    this.routeLabel = 'Lihat rute di aplikasi',
    this.mode = Travel.car,
    this.origin,
  });

  Future<void> _openMaps(BuildContext context) async {
    final url = googleDirections(restaurant, mode, origin);
    for (final launch in [
      LaunchMode.externalNonBrowserApplication,
      LaunchMode.externalApplication,
    ]) {
      try {
        if (await launchUrl(url, mode: launch)) return;
      } catch (_) {
        // Some devices have only a browser installed.
      }
    }
    if (context.mounted) {
      showTopToast(
        context,
        'Google Maps tidak dapat dibuka. Periksa aplikasi atau browser.',
        backgroundColor: Colors.red.shade600,
        icon: Icons.error_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: onRoute,
        icon: const Icon(Icons.directions_outlined),
        label: Text(routeLabel),
      ),
      OutlinedButton.icon(
        onPressed: () => _openMaps(context),
        icon: const Icon(Icons.open_in_new),
        label: const Text('Gunakan Google Maps'),
      ),
    ],
  );
}
