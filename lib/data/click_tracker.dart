import 'package:flutter/foundation.dart';

import 'dummy_restaurants.dart';

/// Model baris untuk Tabel Trending (siap disambungkan ke database/backend).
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
      restaurantName: json['restaurant_name'] as String,
      category: json['category'] as String,
      clickCount: json['click_count'] as int? ?? 0,
      lastClickedAt: json['last_clicked_at'] != null
          ? DateTime.parse(json['last_clicked_at'] as String)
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

/// Sistem pencatatan jumlah klik lokal (kategori & restoran) serta Tabel Trending.
/// Menggunakan ValueNotifier agar UI Home & Search otomatis ter-update saat ada klik.
class ClickTracker {
  ClickTracker._();

  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  // Pencatatan jumlah klik per kategori
  static final Map<String, int> _categoryClicks = {
    for (final cat in kategoriKuliner.where((c) => c != 'Semua')) cat: 0,
  };

  // Tabel Trending lokal (menyimpan statistik popularitas restoran)
  static final Map<String, TrendingEntry> _trendingTable = {
    for (int i = 0; i < dummyRestaurants.length; i++)
      dummyRestaurants[i].name: TrendingEntry(
        restaurantName: dummyRestaurants[i].name,
        category: dummyRestaurants[i].category,
        clickCount: (dummyRestaurants.length - i) * 2,
        lastClickedAt: DateTime.now().subtract(Duration(hours: i + 1)),
      ),
  };

  /// Mencatat klik pada kategori kuliner.
  static void recordCategoryClick(String category) {
    if (category == 'Semua') return;
    _categoryClicks[category] = (_categoryClicks[category] ?? 0) + 1;
    version.value++;
  }

  /// Mencatat klik pada restoran (memperbarui Tabel Trending & klik kategorinya).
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

    // Aktivitas klik restoran juga menambah bobot rekomendasi kategorinya
    if (restaurant.category != 'Semua') {
      _categoryClicks[restaurant.category] =
          (_categoryClicks[restaurant.category] ?? 0) + 1;
    }

    version.value++;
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
      // Jika jumlah klik sama, pertahankan urutan awal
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
    final list = List<Restaurant>.from(dummyRestaurants);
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
    for (final item in dummyRestaurants) {
      if (item.name == name) return item;
    }
    return null;
  }
}
