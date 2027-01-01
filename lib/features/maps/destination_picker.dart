import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:geolocator/geolocator.dart';

import 'location_fix.dart';

class DestinationPicker extends StatefulWidget {
  const DestinationPicker({
    super.key,
    required this.name,
    required this.address,
    this.initial,
    this.pin,
    this.hint = 'Titik ini hanya digunakan selama sesi peta ini.',
  });
  final String name, address, hint;
  final LatLng? pin;
  final LatLng? initial;
  @override
  State<DestinationPicker> createState() => _DestinationPickerState();
}

class _DestinationPickerState extends State<DestinationPicker> {
  late LatLng? selected = widget.pin;
  final controller = MapController();
  bool locating = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> centerOnDevice() async {
    setState(() => locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        throw StateError('GPS');
      }
      Position? recent;
      try {
        recent = await Geolocator.getLastKnownPosition().timeout(
          const Duration(milliseconds: 250),
        );
      } catch (_) {
        /* No cached reading on this device. */
      }
      if (!mounted) return;
      final fix = recent != null && fastFix(recent)
          ? recent
          : await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 12),
              ),
            );
      if (!mounted) return;
      controller.move(LatLng(fix.latitude, fix.longitude), 17);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akurasi ±${fix.accuracy.ceil()} m. Ketuk lokasi tempat makan untuk memilih pin.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'GPS tidak tersedia. Geser peta dan ketuk lokasi secara manual.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih titik tujuan'),
        actions: [
          IconButton(
            tooltip: 'Pusatkan ke lokasi saya',
            onPressed: locating ? null : centerOnDevice,
            icon: locating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            ListTile(
              title: Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                widget.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: controller,
                    options: MapOptions(
                      initialCenter:
                          widget.pin ??
                          widget.initial ??
                          const LatLng(-6.906, 107.613),
                      initialZoom: widget.pin == null && widget.initial == null
                          ? 13
                          : 16,
                      maxZoom: 19,
                      minZoom: 3,
                      onTap: (_, point) => setState(() => selected = point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.example.tubes_mobile_rongawi',
                        maxNativeZoom: 19,
                      ),
                      if (selected != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: selected!,
                              alignment: Alignment.topCenter,
                              width: 48,
                              height: 48,
                              child: const IgnorePointer(
                                child: Icon(
                                  Icons.location_on,
                                  size: 48,
                                  color: Color(0xfff57609),
                                  shadows: [
                                    Shadow(color: Colors.white, blurRadius: 4),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Material(
                      color: Colors.white,
                      child: InkWell(
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                        child: const Text(
                          ' © OpenStreetMap contributors ',
                          style: TextStyle(fontSize: 11, color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    selected == null
                        ? 'Ketuk lokasi tempat makan di peta.'
                        : '${selected!.latitude.toStringAsFixed(6)}, ${selected!.longitude.toStringAsFixed(6)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(widget.hint),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: selected == null
                        ? null
                        : () => Navigator.pop(context, selected),
                    icon: const Icon(Icons.check),
                    label: const Text('Gunakan titik ini'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
