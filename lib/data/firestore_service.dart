import 'package:cloud_firestore/cloud_firestore.dart';

import 'click_tracker.dart';
import '../services/rongawi_cloud.dart';
import 'dummy_restaurants.dart';

/// Service Cloud Firestore untuk Bagian Orang 1:
/// - Koleksi `restaurants`: daftar tempat makan Bandung
/// - Koleksi `trending`: tabel trending & jumlah klik per restoran
/// - Koleksi `category_clicks`: jumlah klik per kategori untuk rekomendasi dinamis
class FirestoreService {
  FirestoreService._();

  static final FirebaseFirestore _db = FirebaseFirestore.instanceFor(app:RongawiCloud.app);

  static CollectionReference<Map<String, dynamic>> get _restaurantsRef =>
      _db.collection('restaurants');

  static CollectionReference<Map<String, dynamic>> get _trendingRef =>
      _db.collection('trending');

  static CollectionReference<Map<String, dynamic>> get _categoryClicksRef =>
      _db.collection('category_clicks');

  static String _docId(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  /// Mengisi data awal ke Firestore secara otomatis jika koleksi masih kosong.
  static Future<void> seedInitialDataIfEmpty() async {
    final restSnap = await _restaurantsRef.limit(1).get();
    if (restSnap.docs.isEmpty) {
      final batch = _db.batch();
      for (final rest in dummyRestaurants) {
        batch.set(_restaurantsRef.doc(_docId(rest.name)), rest.toJson());
      }
      await batch.commit();
    }

    final trendingSnap = await _trendingRef.limit(1).get();
    if (trendingSnap.docs.isEmpty) {
      final batch = _db.batch();
      for (int i = 0; i < dummyRestaurants.length; i++) {
        final rest = dummyRestaurants[i];
        final entry = TrendingEntry(
          restaurantName: rest.name,
          category: rest.category,
          clickCount: (dummyRestaurants.length - i) * 2,
          lastClickedAt: DateTime.now().subtract(Duration(hours: i + 1)),
        );
        batch.set(_trendingRef.doc(_docId(rest.name)), entry.toJson());
      }
      await batch.commit();
    }

    final catSnap = await _categoryClicksRef.limit(1).get();
    if (catSnap.docs.isEmpty) {
      final batch = _db.batch();
      for (final cat in kategoriKuliner.where((c) => c != 'Semua')) {
        batch.set(_categoryClicksRef.doc(_docId(cat)), {
          'category': cat,
          'click_count': 0,
        });
      }
      await batch.commit();
    }
  }

  /// Stream real-time daftar restoran dari Firestore.
  static Stream<List<Restaurant>> getRestaurantsStream() {
    return _restaurantsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final point = data['coordinates'] ?? data['geoPoint'] ?? data['location'];
        if (point is GeoPoint) {
          data['latitude'] = point.latitude;
          data['longitude'] = point.longitude;
          if (data['location'] is GeoPoint) data.remove('location');
        }
        if(data['approximate']==true){
          // Keep the catalog's explicit warning for unverified legacy pins.
          data.remove('latitude');
          data.remove('longitude');
        }
        return Restaurant.fromJson(data);
      }).toList();
    });
  }

  /// Stream real-time Tabel Trending dari Firestore (urut klik tertinggi).
  static Stream<List<TrendingEntry>> getTrendingStream() {
    return _trendingRef
        .orderBy('click_count', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => TrendingEntry.fromJson(doc.data()))
              .toList();
        });
  }

  /// Stream real-time jumlah klik per kategori dari Firestore.
  static Stream<Map<String, int>> getCategoryClicksStream() {
    return _categoryClicksRef.snapshots().map((snapshot) {
      final result = <String, int>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final category = data['category'] as String?;
        final count = (data['click_count'] as num?)?.toInt() ?? 0;
        if (category != null) {
          result[category] = count;
        }
      }
      return result;
    });
  }

  /// Menambah jumlah klik kategori di Firestore.
  static Future<void> incrementCategoryClick(String category) async {
    if (category == 'Semua') return;
    await _categoryClicksRef.doc(_docId(category)).set({
      'category': category,
      'click_count': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }

  /// Menambah jumlah klik restoran pada Tabel Trending & kategorinya di Firestore.
  static Future<void> incrementRestaurantClick(Restaurant restaurant) async {
    await _trendingRef.doc(_docId(restaurant.name)).set({
      'restaurant_name': restaurant.name,
      'category': restaurant.category,
      'click_count': FieldValue.increment(1),
      'last_clicked_at': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));

    if (restaurant.category != 'Semua') {
      await incrementCategoryClick(restaurant.category);
    }
  }

  /// Menyimpan rating pengguna untuk restoran ke koleksi `ratings` & update rata-rata di `restaurants`.
  static Future<void> saveRestaurantRating({
    required String restaurantName,
    required String userId,
    required double rating,
    required double newAverageRating,
    String note = '',
  }) async {
    try {
      final docKey = '${_docId(restaurantName)}_${_docId(userId)}';
      await _db.collection('ratings').doc(docKey).set({
        'restaurant_name': restaurantName,
        'user_id': userId,
        'rating': rating,
        'note': note,
        'updated_at': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      await _restaurantsRef.doc(_docId(restaurantName)).set({
        'rating': newAverageRating,
      }, SetOptions(merge: true));
    } catch (_) {
      // Abaikan jika Firebase belum aktif / offline; data tetap tersimpan lokal.
    }
  }
}
