import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/dummy_restaurants.dart';

class DestinationPicker extends StatefulWidget {
  const DestinationPicker({super.key, required this.place, this.initial});
  final Restaurant place;
  final LatLng? initial;
  @override
  State<DestinationPicker> createState() => _DestinationPickerState();
}

class _DestinationPickerState extends State<DestinationPicker> {
  LatLng? selected;
  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih titik tujuan')),
      body: SafeArea(
        child: Column(
          children: [
            ListTile(title: Text(place.name), subtitle: Text(place.address)),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter:
                          widget.initial ?? const LatLng(-6.906, 107.613),
                      initialZoom: widget.initial == null ? 13 : 16,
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
                  const Text('Titik ini hanya digunakan selama sesi peta ini.'),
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
