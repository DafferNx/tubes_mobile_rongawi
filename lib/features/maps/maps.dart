import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/route_choices.dart';
import '../../core/widgets/top_toast.dart';
import '../../core/widgets/app_image.dart';
import '../../data/click_tracker.dart';
import '../../services/app_storage_service.dart';
import '../../services/rongawi_cloud.dart';
import 'map_catalog.dart';
import 'location_fix.dart';
export 'location_fix.dart';
import 'destination_picker.dart';
import '../../data/dummy_restaurants.dart';
import '../profile/edit_profile_page.dart';
import 'directions.dart';
import 'location_detail_page.dart';
import 'map_panel.dart';
import 'route_panel.dart';

const _accent = Color(0xfff57609);

class MapsPage extends StatefulWidget {
  final Restaurant? initialRestaurant;
  final bool active;
  const MapsPage({super.key, this.initialRestaurant, this.active = true});
  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  final map = MapController();
  final client = http.Client();
  final sheet = DraggableScrollableController();
  final search = TextEditingController();
  double extent = .46;
  Color get surface => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xff202124)
      : Colors.white;
  Color get muted => Theme.of(context).brightness == Brightness.dark
      ? Colors.white70
      : const Color(0xff687282);
  Color get line => Theme.of(context).dividerColor.withValues(alpha: .14);
  StreamSubscription<Position>? tracking;
  StreamSubscription<Position>? measuring;
  double? accuracy;
  DateTime? lastFix;
  bool simulated = false, estimating = false;
  bool virtualDevice = false;
  Map<String, Estimate> estimates = {};
  int batch = 0;
  Timer? estimateTimer;
  String get originLabel => manual
      ? 'Titik pilihan'
      : virtualDevice || simulated
      ? 'Lokasi simulasi'
      : 'GPS ±${accuracy?.ceil() ?? 0} m';
  Restaurant? target;
  LatLng? origin;
  bool manual = false, locating = false, loading = false;
  String? error;
  Travel mode = Travel.motor;
  Directions? route;
  int request = 0, fix = 0, step = 0;
  String query = '', category = 'Semua';
  bool get following => tracking != null;
  LatLng? get destination => target?.mapPoint;
  final submissions = AppStorageService.instance.submissionsNotifier;
  final chosenPins = <String, LatLng>{};
  List<Restaurant> catalog = [];
  Map<String, LatLng> targets = {};

  Restaurant withChosenPin(Restaurant item) {
    final pin = chosenPins[item.mapKey];
    return pin == null
        ? item
        : item.copyWith(latitude: pin.latitude, longitude: pin.longitude);
  }

  void readCatalog() {
    catalog = mapCatalog(ClickTracker.restaurants, [
      for (final sub in submissions.value)
        if (sub.status == 'approved') sub.toRestaurant(),
    ]).map(withChosenPin).toList();
    targets = {for (final item in catalog) item.mapKey: ?item.mapPoint};
  }

  void catalogChanged() {
    final previous = targets;
    final before = destination;
    setState(() {
      readCatalog();
      if (!following && target != null) {
        target =
            catalog.where((r) => r.mapKey == target!.mapKey).firstOrNull ??
            target;
      }
    });
    if (mapEquals(previous, targets)) return;
    if (target == null) {
      if (widget.active && origin != null) {
        refreshEstimates();
      } else {
        batch++;
        estimateTimer?.cancel();
        estimates = {};
        estimating = false;
      }
    } else if (!following && before != destination) {
      select(target);
    }
  }

  Future<void> chooseDestination(Restaurant place) async {
    final pin = await Navigator.of(context, rootNavigator: true).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => DestinationPicker(
          name: place.name,
          address: place.address,
          pin: destination,
          hint: UserProfileData.currentUser.isAdmin
              ? 'Periksa lokasi sebelum menyimpan pin ke katalog.'
              : 'Titik ini hanya digunakan selama sesi peta ini.',
          initial: origin,
        ),
      ),
    );
    if (!mounted || pin == null || target?.mapKey != place.mapKey) return;
    final cloud = AppStorageService.instance.cloud;
    if (cloud != null && UserProfileData.currentUser.isAdmin) {
      final publish = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi lokasi'),
          content: Text(
            'Simpan pin ${place.name} di katalog untuk semua pengguna? Pastikan titik sudah sesuai alamat.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hanya sesi ini'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan ke katalog'),
            ),
          ],
        ),
      );
      if (!mounted || publish == null) return;
      if (publish) {
        try {
          chosenPins.remove(place.mapKey);
          await cloud.verifyPin(
            place.name,
            place.address,
            pin.latitude,
            pin.longitude,
          );
          if (mounted) message('Pin katalog diperbarui.');
        } catch (e) {
          if (mounted) message(cloudError(e));
        }
        return;
      }
    }
    chosenPins[place.mapKey] = pin;
    readCatalog();
    select(withChosenPin(place));
  }

  String tr(String id, String en, [String? su]) =>
      UserProfileData.tr(id, en, su);

  @override
  void initState() {
    super.initState();
    target = widget.initialRestaurant;
    readCatalog();
    if (target != null) {
      target =
          catalog.where((r) => r.mapKey == target!.mapKey).firstOrNull ??
          target;
    }
    AppStorageService.instance.ratingsNotifier.addListener(catalogChanged);
    ClickTracker.version.addListener(catalogChanged);
    submissions.addListener(catalogChanged);
    checkLocationSource();
    refreshIfAllowed();
  }

  Future<void> checkLocationSource() async {
    const channel = OptionalMethodChannel('rongawi/maps');
    final virtual = await channel.invokeMethod<bool>('isVirtualDevice');
    if (mounted && virtual == true) setState(() => virtualDevice = true);
  }

  Future<void> refreshIfAllowed() async {
    final id = fix;
    try {
      final permission = await Geolocator.checkPermission();
      if (mounted &&
          widget.active &&
          id == fix &&
          !manual &&
          !locating &&
          (permission == LocationPermission.always ||
              permission == LocationPermission.whileInUse)) {
        await locate();
      }
    } catch (_) {
      // Manual selection is still available on devices without a GPS service.
    }
  }

  @override
  void didUpdateWidget(MapsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active && oldWidget.active) {
      stopTracking();
      measuring?.cancel();
      fix++;
      locating = false;
    } else if (widget.active && !oldWidget.active) {
      if (!manual) {
        refreshIfAllowed();
      } else if (target == null && estimates.isEmpty) {
        refreshEstimates();
      }
    }
  }

  void stopTracking() {
    tracking?.cancel();
    tracking = null;
  }

  @override
  void dispose() {
    AppStorageService.instance.ratingsNotifier.removeListener(catalogChanged);
    ClickTracker.version.removeListener(catalogChanged);
    submissions.removeListener(catalogChanged);
    stopTracking();
    measuring?.cancel();
    estimateTimer?.cancel();
    client.close();
    sheet.dispose();
    search.dispose();
    map.dispose();
    super.dispose();
  }

  void resetRoute() {
    request++;
    stopTracking();
    loading = false;
    route = null;
    step = 0;
    error = null;
  }

  void select(Restaurant? item) {
    FocusScope.of(context).unfocus();
    setState(() {
      resetRoute();
      target = item;
      extent = .46;
    });
    if (item == null) {
      if (origin != null) refreshEstimates();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && target == null) fit(targets.values.toList());
      });
    } else if (destination != null) {
      map.move(destination!, 16);
      if (origin != null) {
        if (!manual &&
            lastFix != null &&
            DateTime.now().difference(lastFix!).inSeconds > 60) {
          locate();
        } else {
          calculate();
        }
      }
    }
  }

  void fit(List<LatLng> points) {
    if (points.isEmpty) return;
    if (points.length == 1) {
      map.move(points.first, 16);
      return;
    }
    map.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: fitPadding,
        maxZoom: 17,
      ),
    );
  }

  void refreshEstimates() {
    final start = origin, travel = mode;
    final id = ++batch;
    estimateTimer?.cancel();
    if (start == null || targets.isEmpty) {
      setState(() {
        estimates = {};
        estimating = false;
      });
      return;
    }
    final snapshot = targets;
    setState(() {
      estimates = {};
      estimating = true;
    });
    estimateTimer = Timer(const Duration(milliseconds: 140), () async {
      Map<String, Estimate> data;
      try {
        data = await nearbyEstimates(client, start, travel, targets: snapshot);
      } catch (_) {
        data = {};
      }
      if (!mounted || batch != id) return;
      setState(() {
        estimates = data;
        estimating = false;
      });
    });
  }

  void setOrigin(LatLng point, {Position? reading}) {
    measuring?.cancel();
    fix++;
    setState(() {
      resetRoute();
      origin = point;
      manual = reading == null;
      accuracy = reading?.accuracy;
      lastFix = reading?.timestamp;
      simulated = reading?.isMocked ?? false;
      locating = false;
    });
    if (destination != null) {
      map.move(point, 16);
      calculate();
    } else {
      if (sheet.isAttached && extent > .7) sheet.jumpTo(.46);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || origin != point || target != null) return;
        final nearby =
            targets.values.where((p) => meters(p, point) < 5000).toList()
              ..sort((a, b) => meters(a, point).compareTo(meters(b, point)));
        fit([point, ...nearby.take(3)]);
      });
      refreshEstimates();
    }
  }

  void message(String text, {Future<bool> Function()? settings}) {
    showTopToast(
      context,
      text,
      backgroundColor: Colors.grey.shade900,
      icon: Icons.info_outline,
      duration: const Duration(milliseconds: 3500),
      actionLabel: settings == null ? null : 'Pengaturan',
      onAction: settings == null ? null : () => settings(),
    );
  }

  Future<void> locate() async {
    if (locating || !widget.active) return;
    final id = ++fix;
    setState(() => locating = true);
    bool current() => mounted && fix == id;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!current()) return;
      if (!enabled) {
        message(
          'Aktifkan GPS atau tekan lama di peta.',
          settings: Geolocator.openLocationSettings,
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (!current()) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!current()) return;
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        message(
          'Izin lokasi ditolak. Tekan lama di peta untuk memilih titik awal.',
          settings: permission == LocationPermission.deniedForever
              ? Geolocator.openAppSettings
              : null,
        );
        return;
      }
      if (await Geolocator.getLocationAccuracy() ==
          LocationAccuracyStatus.reduced) {
        if (current()) {
          message(
            'Aktifkan lokasi presisi untuk rute yang lebih akurat.',
            settings: Geolocator.openAppSettings,
          );
        }
        return;
      }
      if (!current()) return;
      final ready = Completer<void>();
      Timer? settle;
      Position? best;
      void consider(Position p) {
        if (!current() || ready.isCompleted || !usableFix(p)) return;
        if (best == null || p.accuracy <= best!.accuracy) best = p;
        if (p.accuracy <= 12) {
          ready.complete();
        } else {
          // Give the receiver a short window to improve a usable reading.
          settle ??= Timer(const Duration(milliseconds: 1200), () {
            if (!ready.isCompleted) ready.complete();
          });
        }
      }

      measuring =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 0,
            ),
          ).listen(
            consider,
            onError: (Object e) {
              if (!ready.isCompleted) ready.complete();
            },
          );
      unawaited(
        Geolocator.getLastKnownPosition()
            .then((p) {
              if (p != null && fastFix(p)) consider(p);
            })
            .catchError((Object _) {}),
      );
      try {
        await ready.future.timeout(
          const Duration(seconds: 10),
          onTimeout: () {},
        );
      } finally {
        settle?.cancel();
      }
      if (!current()) return;
      final p = best;
      if (p == null) {
        message(
          'GPS belum cukup akurat. Coba di ruang terbuka atau pilih titik di peta.',
        );
        return;
      }
      setOrigin(LatLng(p.latitude, p.longitude), reading: p);
    } catch (_) {
      if (current()) {
        message('Lokasi belum ditemukan. Coba lagi atau tekan lama di peta.');
      }
    } finally {
      if (current()) {
        measuring?.cancel();
        setState(() => locating = false);
      }
    }
  }

  Future<void> calculate() async {
    final start = origin, end = destination;
    if (start == null || end == null) return;
    setState(() {
      resetRoute();
      loading = true;
    });
    final id = request;
    try {
      final result = await getDirections(client, start, end, mode);
      if (!mounted || request != id) return;
      setState(() {
        route = result;
        loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && request == id && !following) {
          fit([start, ...result.points, end]);
        }
      });
    } catch (_) {
      if (!mounted || request != id) return;
      setState(() {
        loading = false;
        error = 'Rute tidak ditemukan. Cek koneksi atau ubah titik awal.';
      });
    }
  }

  void startTracking() {
    final path = route!;
    final id = request;
    map.move(origin!, 17);
    setState(() {
      tracking =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 3,
            ),
          ).listen(
            (p) {
              if (!mounted || request != id || !following) return;
              if (!usableFix(p) ||
                  (lastFix != null && p.timestamp.isBefore(lastFix!))) {
                return;
              }
              final here = LatLng(p.latitude, p.longitude);
              map.move(here, 17);
              setState(() {
                origin = here;
                accuracy = p.accuracy;
                lastFix = p.timestamp;
                simulated = p.isMocked;
              });
              if (p.accuracy <= 20 && meters(here, destination!) < 25) {
                stopTracking();
                message('Kamu sudah dekat dengan titik tujuan.');
                select(null);
                return;
              }
              final progress = path.progress(here);
              if (progress.offRoute) {
                calculate();
                message('Rute diperbarui. Mulai lagi setelah rute tersedia.');
              } else {
                setState(() => step = progress.step);
              }
            },
            onError: (Object e) {
              if (mounted && id == request) {
                setState(stopTracking);
                message('GPS terputus. Periksa izin lokasi.');
              }
            },
            cancelOnError: true,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final places = catalog
        .where(
          (r) =>
              (category == 'Semua' || r.category == category) &&
              '${r.name} ${r.category} ${r.address}'.toLowerCase().contains(
                query,
              ),
        )
        .toList();
    double distance(Restaurant r) =>
        estimates[r.mapKey]?.meters ?? meters(origin!, targets[r.mapKey]!);
    if (origin != null) {
      places.sort((a, b) {
        if (!targets.containsKey(a.mapKey)) {
          return targets.containsKey(b.mapKey) ? 1 : 0;
        }
        if (!targets.containsKey(b.mapKey)) return -1;
        if (estimates.containsKey(a.mapKey) !=
            estimates.containsKey(b.mapKey)) {
          return estimates.containsKey(a.mapKey) ? -1 : 1;
        }
        return distance(a).compareTo(distance(b));
      });
    }

    final selected = target;
    // Only the end of the scrollable content needs to clear the floating bar.
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 0.0
        : MediaQuery.paddingOf(context).bottom + 80;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: surface,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final bottom = selected == null ? box.maxHeight * extent : 0.0;
            return Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, viewport) {
                      final visibleHeight = viewport.maxHeight - bottom;
                      return Stack(
                        children: [
                          Positioned.fill(
                            bottom: (bottom - 30).clamp(0.0, box.maxHeight),
                            child: mapView(places),
                          ),
                          if (extent < .75) ...[
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 12,
                              child: header(),
                            ),
                            if (selected == null && visibleHeight > 240)
                              Positioned(
                                top: 74,
                                left: 0,
                                right: 0,
                                child: categories(),
                              ),
                            if (visibleHeight > 145)
                              Positioned(
                                bottom: bottom + 14,
                                right: 14,
                                child: Column(
                                  children: [
                                    if (visibleHeight > 235) ...[
                                      floating(
                                        IconButton(
                                          tooltip: 'Lihat semua titik',
                                          onPressed: () {
                                            final points = selected == null
                                                ? [
                                                    for (final item in places)
                                                      ?targets[item.mapKey],
                                                  ]
                                                : [
                                                    ?origin,
                                                    ?destination,
                                                    ...?route?.points,
                                                  ];
                                            if (points.isNotEmpty) fit(points);
                                          },
                                          icon: const Icon(
                                            Icons.center_focus_strong_rounded,
                                            size: 21,
                                          ),
                                        ),
                                        radius: 15,
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    floating(
                                      IconButton(
                                        tooltip: 'Lokasi saya',
                                        onPressed: locating || following
                                            ? null
                                            : locate,
                                        icon: locating
                                            ? const SizedBox.square(
                                                dimension: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.my_location_rounded,
                                                color: Color(0xff1769df),
                                                size: 22,
                                              ),
                                      ),
                                      radius: 15,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          Positioned(
                            left: 0,
                            bottom: bottom + 3,
                            child: Material(
                              color: Colors.white.withValues(alpha: .9),
                              child: InkWell(
                                onTap: () => launchUrl(
                                  Uri.parse(
                                    'https://www.openstreetmap.org/copyright',
                                  ),
                                ),
                                child: const Text(
                                  ' © OpenStreetMap contributors ',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (selected == null)
                            NotificationListener<
                              DraggableScrollableNotification
                            >(
                              onNotification: (n) {
                                if ((extent - n.extent).abs() > .001) {
                                  setState(() => extent = n.extent);
                                }
                                return false;
                              },
                              child: MapPanel(
                                controller: sheet,
                                restingSize: .46,
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: bottomInset),
                                  child: panelContent(places, distance),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                if (selected != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: box.maxHeight * .60),
                    child: RoutePanel(
                      key: ValueKey(selected.name),
                      bottomInset: bottomInset,
                      summary: routeSummary(selected),
                      onResizeEnd: () {
                        final current = route;
                        if (mounted &&
                            current != null &&
                            !following &&
                            origin != null &&
                            destination != null) {
                          fit([origin!, ...current.points, destination!]);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: preview(selected),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget panelContent(
    List<Restaurant> places,
    double Function(Restaurant) distance,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              origin == null
                  ? 'Kuliner Bandung'
                  : tr(
                      'Kuliner terdekat',
                      'Nearby places',
                      'Kuliner pangdeukeutna',
                    ),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -.6,
              ),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xffe76400),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(40, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(
              extent > .7
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_up_rounded,
              size: 19,
            ),
            onPressed: () => resize(extent > .7 ? 0.46 : .91),
            label: Text(
              extent > .7 ? 'Ringkas' : 'Lihat semua',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
      if (extent >= .75) categories(),
      Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: locating ? null : locate,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    if (locating)
                      const SizedBox.square(
                        dimension: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _accent,
                        ),
                      )
                    else
                      Icon(
                        Icons.my_location_rounded,
                        size: 16,
                        color: origin == null
                            ? const Color(0xff2065ce)
                            : const Color(0xff168267),
                      ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        locating
                            ? 'Mencari lokasi…'
                            : origin == null
                            ? 'Gunakan lokasi saya'
                            : originLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: origin == null
                              ? const Color(0xff2065ce)
                              : muted,
                        ),
                      ),
                    ),
                    if (!locating)
                      Icon(Icons.chevron_right_rounded, color: muted, size: 17),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<Travel>(
            tooltip: 'Pilih kendaraan',
            initialValue: mode,
            onSelected: (m) {
              if (mode == m) return;
              setState(() => mode = m);
              refreshEstimates();
            },
            itemBuilder: (_) => [
              for (final m in Travel.values)
                PopupMenuItem(
                  value: m,
                  child: Row(
                    children: [
                      Icon(vehicleIcon(m), color: _accent),
                      const SizedBox(width: 10),
                      Text(m.label),
                    ],
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(vehicleIcon(mode), color: _accent, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    mode.label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 17,
                    color: _accent,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (origin == null && !locating)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Aktifkan GPS atau tekan lama di peta untuk melihat waktu dan jarak.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ),
      if (origin != null && !estimating && estimates.length < targets.length)
        TextButton.icon(
          onPressed: refreshEstimates,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi estimasi rute'),
        ),
      if (places.isEmpty)
        Column(
          children: [
            const Icon(Icons.search_off_rounded, size: 34, color: _accent),
            const Text('Tempat tidak ditemukan'),
            TextButton(
              onPressed: () => setState(() {
                search.clear();
                query = '';
                category = 'Semua';
              }),
              child: const Text('Hapus filter'),
            ),
          ],
        ),
      for (final item in places)
        placeCard(
          item,
          origin == null || item.mapPoint == null ? null : distance(item),
        ),
    ],
  );
  void resize(double size) => sheet.animateTo(
    size,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
  );

  EdgeInsets get fitPadding {
    if (target == null) return const EdgeInsets.fromLTRB(38, 168, 52, 64);
    final height = map.camera.nonRotatedSize.height;
    return EdgeInsets.fromLTRB(
      36,
      (height * .34).clamp(0, 112),
      60,
      (height * .16).clamp(0, 58),
    );
  }

  Widget floating(Widget child, {double radius = 20}) => Material(
    color: surface,
    borderRadius: BorderRadius.circular(radius),
    elevation: 5,
    shadowColor: const Color(0x55000000),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  Widget header() => floating(
    SizedBox(
      height: 52,
      child: target == null
          ? TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              onTap: () {
                if (extent > .4) resize(.18);
              },
              onSubmitted: (_) => resize(.46),
              onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: tr(
                  'Cari kuliner atau jalan',
                  'Search food or street',
                  'Pilarian kuliner',
                ),
                hintStyle: TextStyle(fontSize: 14, color: muted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _accent,
                  size: 25,
                ),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () => setState(() {
                          search.clear();
                          query = '';
                        }),
                        icon: const Icon(Icons.close_rounded),
                      )
                    : IconButton(
                        tooltip: 'Cara memilih lokasi',
                        onPressed: () => message(
                          'Tekan lama di peta untuk memilih titik awal atau ketuk ikon GPS.',
                        ),
                        icon: Icon(
                          Icons.info_outline_rounded,
                          color: muted,
                          size: 20,
                        ),
                      ),
              ),
            )
          : Row(
              children: [
                IconButton(
                  tooltip: 'Kembali ke peta',
                  onPressed: () => select(null),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    following ? 'Navigasi aktif' : 'Rute perjalanan',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Icon(Icons.route_rounded, color: _accent),
                const SizedBox(width: 18),
              ],
            ),
    ),
  );

  Widget categories() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.fromLTRB(extent >= .75 ? 0 : 16, 2, 12, 8),
    child: Row(
      children: [
        for (final c in {
          ...kategoriKuliner,
          ...catalog.map((item) => item.category),
        })
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              elevation: 3,
              shadowColor: const Color(0x40000000),
              color: category == c ? _accent : surface,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() => category = c);
                  final points = [
                    for (final item in catalog)
                      if (c == 'Semua' || item.category == c)
                        ?targets[item.mapKey],
                  ];
                  if (points.isNotEmpty && extent < .7) fit(points);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        switch (c) {
                          'Semua' => Icons.grid_view_rounded,
                          'Cafe' => Icons.local_cafe_rounded,
                          'Seblak' => Icons.local_fire_department_rounded,
                          'Mie Ayam' => Icons.ramen_dining_rounded,
                          'Bakso' => Icons.soup_kitchen_rounded,
                          _ => Icons.restaurant_rounded,
                        },
                        color: category == c ? Colors.white : _accent,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        c,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: category == c ? Colors.white : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget mapView(List<Restaurant> places) => FlutterMap(
    mapController: map,
    options: MapOptions(
      initialCenter: destination ?? const LatLng(-6.906, 107.613),
      initialZoom: destination == null ? 13 : 16,
      // Only fit the catalog in overview mode, before the controller attaches.
      initialCameraFit: target == null && targets.length > 1
          ? CameraFit.coordinates(
              coordinates: targets.values.toList(),
              maxZoom: 17,
              padding: fitPadding,
            )
          : null,
      maxZoom: 19,
      minZoom: 3,
      onTap: (_, _) {
        FocusScope.of(context).unfocus();
        if (target == null && extent > .6) resize(.46);
      },
      onLongPress: following ? null : (_, p) => setOrigin(p),
    ),
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.example.tubes_mobile_rongawi',
        maxNativeZoom: 19,
      ),
      if (origin != null && accuracy != null)
        CircleLayer(
          circles: [
            CircleMarker(
              point: origin!,
              radius: accuracy!,
              useRadiusInMeter: true,
              color: const Color(0x24206cff),
              borderColor: const Color(0x66206cff),
              borderStrokeWidth: 1,
            ),
          ],
        ),
      if (route != null)
        PolylineLayer(
          polylines: [
            Polyline(
              points: route!.points,
              color: _accent,
              strokeWidth: 6,
              borderColor: Colors.white,
              borderStrokeWidth: 2,
            ),
          ],
        ),
      MarkerLayer(
        markers: [
          for (final item in target == null ? places : [target!])
            if (item.mapPoint case final point?)
              Marker(
                point: point,
                width: 46,
                height: 46,
                alignment: Alignment.topCenter,
                child: Tooltip(
                  message: item.name,
                  child: GestureDetector(
                    onTap: following ? null : () => select(item),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 46,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              blurRadius: 6,
                              color: Colors.black38,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        const Icon(Icons.location_on, size: 41, color: _accent),
                        Positioned(
                          top: 8,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: _accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.category == 'Cafe'
                                  ? Icons.local_cafe_rounded
                                  : Icons.restaurant_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          if (origin != null)
            Marker(
              point: origin!,
              width: 38,
              height: 38,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: Color(0x30206cff),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xff206cff),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: manual
                        ? const Icon(Icons.flag, size: 12, color: Colors.white)
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  IconData vehicleIcon(Travel m) => switch (m) {
    Travel.motor => Icons.two_wheeler_rounded,
    Travel.car => Icons.directions_car_rounded,
    Travel.walk => Icons.directions_walk_rounded,
  };

  Widget placeCard(Restaurant item, double? distance) {
    final estimate = estimates[item.mapKey];
    final approximate = item.isApproximate;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => LocationDetailPage(
                restaurant: item,
                onRoute: () {
                  Navigator.pop(ctx);
                  select(item);
                },
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      AppImage(
                        path: item.imageUrl,
                        width: 80,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        left: 5,
                        bottom: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xffffc043),
                                size: 15,
                              ),
                              Text(
                                ' ${AppStorageService.instance.getEffectiveRating(item.name, item.rating)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          letterSpacing: -.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.category}  ·  ${item.priceRange}',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 7),
                      if (distance != null)
                        Row(
                          children: [
                            Icon(
                              estimate == null
                                  ? Icons.near_me_rounded
                                  : Icons.schedule_rounded,
                              size: 15,
                              color: _accent,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                estimating
                                    ? 'Menghitung…'
                                    : estimate == null
                                    ? '${distanceText(distance)} lurus'
                                    : '${estimate.minutes} menit  ·  ${distanceText(estimate.meters)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (item.mapPoint == null ||
                          approximate ||
                          chosenPins.containsKey(item.mapKey))
                        Text(
                          item.mapPoint == null
                              ? 'Pilih titik tujuan'
                              : approximate
                              ? 'Pin perkiraan'
                              : 'Pin pilihanmu',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Rute ke ${item.name}',
                  onPressed: () => select(item),
                  style: IconButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.directions_rounded, size: 24),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget routeSummary(Restaurant place) {
    final current = route;
    return Row(
      children: [
        const Icon(Icons.navigation_rounded, color: _accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                following && current != null
                    ? current.steps[step].text
                    : place.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                current == null
                    ? (loading ? 'Menghitung rute…' : mode.label)
                    : following
                    ? place.name
                    : '${mode.label}  ·  ${current.minutes} menit  ·  ${distanceText(current.length)}',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            ],
          ),
        ),
        const Icon(Icons.keyboard_arrow_up_rounded),
      ],
    );
  }

  List<Widget> preview(Restaurant place) {
    final result = route;
    return [
      if (following && result != null) ...[
        Row(
          children: [
            const Icon(Icons.navigation_rounded, color: _accent, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                result.steps[step].text,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        if (step + 1 < result.steps.length)
          Text('Berikutnya • ${result.steps[step + 1].text}'),
        const Divider(height: 24),
      ],
      Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AppImage(
              path: place.imageUrl,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -.4,
                  ),
                ),
                Text(
                  place.address,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ],
            ),
          ),
          if (!following && destination != null)
            IconButton(
              tooltip: 'Sesuaikan titik tujuan',
              onPressed: () => chooseDestination(place),
              icon: const Icon(Icons.edit_location_alt_outlined),
            ),
          if (!following && chosenPins.containsKey(place.mapKey))
            IconButton(
              tooltip: 'Batalkan perubahan pin',
              onPressed: () {
                chosenPins.remove(place.mapKey);
                readCatalog();
                select(
                  catalog.where((r) => r.mapKey == place.mapKey).firstOrNull ??
                      widget.initialRestaurant,
                );
              },
              icon: const Icon(Icons.undo_rounded),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (following)
        FilledButton.icon(
          onPressed: () => select(null),
          icon: const Icon(Icons.stop),
          label: const Text('Akhiri navigasi'),
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
          ),
        )
      else ...[
        Row(
          children: [
            for (final m in Travel.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: mode == m
                        ? _accent.withValues(alpha: .13)
                        : line.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () {
                        if (mode == m) return;
                        setState(() => mode = m);
                        calculate();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              [
                                Icons.two_wheeler,
                                Icons.directions_car_rounded,
                                Icons.directions_walk_rounded,
                              ][m.index],
                              color: mode == m ? _accent : muted,
                              size: 19,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: mode == m ? _accent : muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (loading) const LinearProgressIndicator(color: _accent),
        if (error != null) Text(error!),
        if (result != null)
          Row(
            children: [
              Text(
                '${result.minutes} menit',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '  •  ${distanceText(result.length)}',
                style: TextStyle(
                  color: muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => showSteps(result),
                child: const Text(
                  'Petunjuk',
                  style: TextStyle(color: _accent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        Text(
          destination == null
              ? 'Lokasi belum tercatat. Tentukan titik di peta atau cari alamat di Google Maps.'
              : origin == null
              ? 'Gunakan GPS atau tekan lama di peta untuk pilih titik awal.'
              : '$originLabel${place.isApproximate ? " • Pin tujuan perkiraan" : ""}',
          style: TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        FilledButtonTheme(
          data: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              minimumSize: const Size.fromHeight(46),
            ),
          ),
          child: OutlinedButtonTheme(
            data: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: _accent,
                side: BorderSide(color: _accent.withValues(alpha: .5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                minimumSize: const Size.fromHeight(44),
              ),
            ),
            child: RouteChoices(
              restaurant: place,
              mode: mode,
              origin: manual ? origin : null,
              routeLabel: destination == null
                  ? 'Pilih titik tujuan'
                  : origin == null ||
                        (result == null && error == null && !loading)
                  ? 'Gunakan GPS untuk rute'
                  : error != null
                  ? 'Coba lagi'
                  : manual
                  ? 'Lihat petunjuk di aplikasi'
                  : 'Mulai navigasi di aplikasi',
              onRoute: destination == null
                  ? () => chooseDestination(place)
                  : loading || locating
                  ? null
                  : origin == null
                  ? locate
                  : error != null
                  ? calculate
                  : result == null
                  ? locate
                  : manual
                  ? () => showSteps(result)
                  : startTracking,
            ),
          ),
        ),
      ],
      if (result != null && following)
        TextButton(
          onPressed: () => showSteps(result),
          child: const Text('Petunjuk perjalanan'),
        ),
      const SizedBox(height: 8),
      Text(
        'Rute oleh Valhalla • Pastikan alamat tujuan sebelum berangkat.',
        textAlign: TextAlign.center,
        style: TextStyle(color: muted, fontSize: 11),
      ),
    ];
  }

  void showSteps(Directions result) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          itemCount: result.steps.length,
          itemBuilder: (_, i) => ListTile(
            leading: Text('${i + 1}'),
            title: Text(result.steps[i].text),
            onTap: () {
              Navigator.pop(ctx);
              if (mounted) map.move(result.points[result.steps[i].index], 17);
            },
          ),
        ),
      ),
    );
  }
}
