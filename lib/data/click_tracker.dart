import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dummy_restaurants.dart';
import 'firestore_service.dart';

/// Model baris untuk Tabel Trending (tersimpan di koleksi `trending` Firestore).
class TrendingEntry {
  final String restaurantName;
  final String category;
  int clickCount;
  DateTime lastClickedAt;

  TrendingEntry({
    required this.restaurantName,
    required this.category,
    required this.clickCount,
    required this.lastClickedAt,
  });

  factory TrendingEntry.fromJson(Map<String, dynamic> json) {
    return TrendingEntry(
      restaurantName: json['restaurant_name'] as String? ?? '',
      category: json['category'] as String? ?? 'Semua',
      clickCount: (json['click_count'] as num?)?.toInt() ?? 0,
      lastClickedAt: json['last_clicked_at'] != null
          ? DateTime.tryParse(json['last_clicked_at'] as String) ??
                DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurant_name': restaurantName,
      'category': category,
      'click_count': clickCount,
      'last_clicked_at': lastClickedAt.toIso8601String(),
    };
  }
}

/// Sistem pencatatan jumlah klik (kategori & restoran) serta Tabel Trending.
/// Tersinkronisasi real-time dengan Cloud Firestore dan tetap aman jika offline.
class ClickTracker {
  ClickTracker._();

  static final ValueNotifier<int> version = ValueNotifier<int>(0);
  static bool _isFirebaseReady = false;
  static bool _isSyncStarted = false;

  static StreamSubscription<List<Restaurant>>? _restaurantsSub;
  static StreamSubscription<List<TrendingEntry>>? _trendingSub;
  static StreamSubscription<Map<String, int>>? _categoryClicksSub;

  // Daftar restoran aktif (awal dari dummy, lalu otomatis disinkronkan dari Firestore)
  static List<Restaurant> _restaurants = List<Restaurant>.from(
    dummyRestaurants,
  );

  // Pencatatan jumlah klik per kategori
  static final Map<String, int> _categoryClicks = {
    for (final cat in kategoriKuliner.where((c) => c != 'Semua')) cat: 0,
  };

  // Tabel Trending (menyimpan statistik popularitas restoran)
  static final Map<String, TrendingEntry> _trendingTable = {
    for (int i = 0; i < dummyRestaurants.length; i++)
      dummyRestaurants[i].name: TrendingEntry(
        restaurantName: dummyRestaurants[i].name,
        category: dummyRestaurants[i].category,
        clickCount: (dummyRestaurants.length - i) * 2,
        lastClickedAt: DateTime.now().subtract(Duration(hours: i + 1)),
      ),
  };

  /// Daftar restoran terbaru (dari Firestore jika terhubung, atau dummy lokal).
  static List<Restaurant> get restaurants => _restaurants;

  /// Mengaktifkan sinkronisasi real-time dengan Cloud Firestore.
  static Future<void> initFirebaseSync() async {
    if (_isSyncStarted) return;
    _isSyncStarted = true;

    try {
      // Catalog seeding is an administrator operation.
      _isFirebaseReady = true;

      _restaurantsSub = FirestoreService.getRestaurantsStream().listen((items) {
        if (items.isNotEmpty) {
          _restaurants = items;
          version.value++;
        }
      }, onError: (Object error) {
        debugPrint('Firestore restaurants stream error: $error');
      });

      _trendingSub = FirestoreService.getTrendingStream().listen((entries) {
        if (entries.isNotEmpty) {
          _trendingTable
            ..clear()
            ..addEntries(
              entries.map((e) => MapEntry(e.restaurantName, e)),
            );
          version.value++;
        }
      }, onError: (Object error) {
        debugPrint('Firestore trending stream error: $error');
      });

      _categoryClicksSub = FirestoreService.getCategoryClicksStream().listen((
        counts,
      ) {
        if (counts.isNotEmpty) {
          _categoryClicks.addAll(counts);
          version.value++;
        }
      }, onError: (Object error) {
        debugPrint('Firestore category_clicks stream error: $error');
      });
    } catch (e) {
      debugPrint('Gagal sinkronisasi Firestore (fallback ke data lokal): $e');
    }
  }

  /// Mencatat klik pada kategori kuliner (lokal + simpan ke Firestore).
  static void recordCategoryClick(String category) {
    if (category == 'Semua') return;
    _categoryClicks[category] = (_categoryClicks[category] ?? 0) + 1;
    version.value++;

    if (_isFirebaseReady) {
      FirestoreService.incrementCategoryClick(category).catchError((Object e) {
        debugPrint('Gagal update klik kategori ke Firestore: $e');
      });
    }
  }

  /// Mencatat klik pada restoran (memperbarui Tabel Trending & kategori di lokal + Firestore).
  static void recordRestaurantClick(Restaurant restaurant) {
    final existing = _trendingTable[restaurant.name];
    if (existing != null) {
      existing.clickCount += 1;
      existing.lastClickedAt = DateTime.now();
    } else {
      _trendingTable[restaurant.name] = TrendingEntry(
        restaurantName: restaurant.name,
        category: restaurant.category,
        clickCount: 1,
        lastClickedAt: DateTime.now(),
      );
    }

    if (restaurant.category != 'Semua') {
      _categoryClicks[restaurant.category] =
          (_categoryClicks[restaurant.category] ?? 0) + 1;
    }

    version.value++;

    if (_isFirebaseReady) {
      FirestoreService.incrementRestaurantClick(restaurant).catchError((
        Object e,
      ) {
        debugPrint('Gagal update klik restoran ke Firestore: $e');
      });
    }
  }

  /// Mengambil jumlah klik untuk kategori tertentu.
  static int getCategoryClickCount(String category) {
    return _categoryClicks[category] ?? 0;
  }

  /// Mengambil jumlah klik untuk restoran tertentu.
  static int getRestaurantClickCount(String restaurantName) {
    return _trendingTable[restaurantName]?.clickCount ?? 0;
  }

  /// Mengembalikan daftar kategori yang diurutkan berdasarkan klik terbanyak.
  /// 'Semua' selalu tetap berada di posisi pertama.
  static List<String> getRecommendedCategories() {
    final otherCategories = kategoriKuliner
        .where((cat) => cat != 'Semua')
        .toList();

    otherCategories.sort((a, b) {
      final clickB = _categoryClicks[b] ?? 0;
      final clickA = _categoryClicks[a] ?? 0;
      if (clickB != clickA) {
        return clickB.compareTo(clickA);
      }
      return kategoriKuliner.indexOf(a).compareTo(kategoriKuliner.indexOf(b));
    });

    return ['Semua', ...otherCategories];
  }

  /// Mengembalikan isi Tabel Trending diurutkan dari klik tertinggi.
  static List<TrendingEntry> getTrendingTable() {
    final entries = _trendingTable.values.toList();
    entries.sort((a, b) {
      final cmp = b.clickCount.compareTo(a.clickCount);
      if (cmp != 0) return cmp;
      return b.lastClickedAt.compareTo(a.lastClickedAt);
    });
    return entries;
  }

  /// Mengembalikan daftar restoran diurutkan berdasarkan jumlah klik terbanyak.
  static List<Restaurant> getTrendingRestaurants() {
    final list = List<Restaurant>.from(_restaurants);
    list.sort((a, b) {
      final clickB = getRestaurantClickCount(b.name);
      final clickA = getRestaurantClickCount(a.name);
      if (clickB != clickA) {
        return clickB.compareTo(clickA);
      }
      return b.rating.compareTo(a.rating);
    });
    return list;
  }

  /// Mengembalikan objek Restaurant berdasarkan nama (untuk navigasi dari Tabel Trending).
  static Restaurant? findRestaurantByName(String name) {
    for (final item in _restaurants) {
      if (item.name == name) return item;
    }
    return null;
  }

  /// Membersihkan stream subscription jika diperlukan.
  static Future<void> dispose() async {
    await _restaurantsSub?.cancel();
    await _trendingSub?.cancel();
    await _categoryClicksSub?.cancel();
    _isSyncStarted = false;
  }
}
