import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/dummy_restaurants.dart';
import '../features/profile/edit_profile_page.dart';
import 'notification_service.dart';
import 'rongawi_cloud.dart';
import '../data/click_tracker.dart';

/// Konstanta nama koleksi Firebase Firestore sesuai kesepakatan tim.
class FirestoreCollections {
  static const String restaurants = 'restaurants';
  static const String trending = 'trending';
  static const String categoryStats = 'category_stats';
  static const String reviews = 'reviews';
  static const String users = 'users';
  static const String favorites = 'favorites';
  static const String submissions = 'submissions';
  static const String friends = 'friends';
}

class TrendingStat {
  final String restaurantName;
  final String category;
  final int clickCount;
  final String lastClickedAt;

  const TrendingStat({
    required this.restaurantName,
    required this.category,
    required this.clickCount,
    required this.lastClickedAt,
  });

  TrendingStat copyWith({int? clickCount, String? lastClickedAt}) =>
      TrendingStat(
        restaurantName: restaurantName,
        category: category,
        clickCount: clickCount ?? this.clickCount,
        lastClickedAt: lastClickedAt ?? this.lastClickedAt,
      );

  Map<String, dynamic> toJson() => {
    'restaurantName': restaurantName,
    'category': category,
    'clickCount': clickCount,
    'lastClickedAt': lastClickedAt,
  };

  factory TrendingStat.fromJson(Map<String, dynamic> json) => TrendingStat(
    restaurantName: (json['restaurantName'] ?? '').toString(),
    category: (json['category'] ?? '').toString(),
    clickCount: (json['clickCount'] is int)
        ? json['clickCount'] as int
        : int.tryParse('${json['clickCount']}') ?? 0,
    lastClickedAt: (json['lastClickedAt'] ?? DateTime.now().toIso8601String())
        .toString(),
  );
}

class FavoriteRecord {
  final String userId;
  final String restaurantName;
  final String createdAt;

  const FavoriteRecord({
    required this.userId,
    required this.restaurantName,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'restaurantName': restaurantName,
    'createdAt': createdAt,
  };

  factory FavoriteRecord.fromJson(Map<String, dynamic> json) => FavoriteRecord(
    userId: (json['userId'] ?? '').toString(),
    restaurantName: (json['restaurantName'] ?? '').toString(),
    createdAt: (json['createdAt'] ?? DateTime.now().toIso8601String())
        .toString(),
  );
}

class RatingRecord {
  final String userId;
  final String userName;
  final String targetKey; // nama restoran atau 'menu:<nama_menu>'
  final double rating; // 1.0 - 5.0
  final String note;
  final String updatedAt;

  const RatingRecord({
    required this.userId,
    required this.userName,
    required this.targetKey,
    required this.rating,
    this.note = '',
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'userName': userName,
    'targetKey': targetKey,
    'rating': rating,
    'note': note,
    'updatedAt': updatedAt,
  };

  factory RatingRecord.fromJson(Map<String, dynamic> json) => RatingRecord(
    userId: (json['userId'] ?? 'guest').toString(),
    userName: (json['userName'] ?? 'Pengguna').toString(),
    targetKey: (json['targetKey'] ?? '').toString(),
    rating: (json['rating'] is num)
        ? (json['rating'] as num).toDouble()
        : double.tryParse('${json['rating']}') ?? 5.0,
    note: (json['note'] ?? '').toString(),
    updatedAt: (json['updatedAt'] ?? DateTime.now().toIso8601String())
        .toString(),
  );
}

class AuthAccount {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String password;
  final String location;
  final String bio;
  final String favoriteCategory;
  final String avatarUrl;
  final String? uploadedFileName;
  final String role; // 'user' | 'admin'
  final String createdAt;

  const AuthAccount({
    this.uid = '',
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.location,
    required this.bio,
    required this.favoriteCategory,
    required this.avatarUrl,
    this.uploadedFileName,
    this.role = 'user',
    this.createdAt = '',
  });

  AuthAccount copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phone,
    String? password,
    String? location,
    String? bio,
    String? favoriteCategory,
    String? avatarUrl,
    String? uploadedFileName,
    bool clearUploadedFileName = false,
    String? role,
    String? createdAt,
  }) {
    return AuthAccount(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      favoriteCategory: favoriteCategory ?? this.favoriteCategory,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      uploadedFileName: clearUploadedFileName
          ? null
          : (uploadedFileName ?? this.uploadedFileName),
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Representasi untuk dokumen Firestore koleksi `users` (tanpa password mentah).
  Map<String, dynamic> toFirestore() => {
    'uid': uid.isEmpty ? email : uid,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'location': location,
    'bio': bio,
    'favoriteCategory': favoriteCategory,
    'avatarUrl': avatarUrl,
    'role': role,
    'createdAt': createdAt.isEmpty
        ? DateTime.now().toIso8601String()
        : createdAt,
  };

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'password': password,
    'location': location,
    'bio': bio,
    'favoriteCategory': favoriteCategory,
    'avatarUrl': avatarUrl,
    'uploadedFileName': uploadedFileName,
    'role': role,
    'createdAt': createdAt,
  };

  factory AuthAccount.fromJson(Map<String, dynamic> json) => AuthAccount(
    uid: (json['uid'] ?? '').toString(),
    fullName: (json['fullName'] ?? 'Pengguna').toString(),
    email: (json['email'] ?? '').toString(),
    phone: (json['phone'] ?? '').toString(),
    password: (json['password'] ?? 'bandung123').toString(),
    location: (json['location'] ?? 'Dago').toString(),
    bio: (json['bio'] ?? '').toString(),
    favoriteCategory: (json['favoriteCategory'] ?? 'Seblak').toString(),
    avatarUrl: (json['avatarUrl'] ?? '').toString(),
    uploadedFileName: json['uploadedFileName'] as String?,
    role: (json['role'] ?? 'user').toString(),
    createdAt: (json['createdAt'] ?? '').toString(),
  );
}

class PlaceSubmission {
  final String id;
  final String name;
  final String address;
  final String category;
  final String location;
  final String priceRange;
  final String openHours;
  final String mapsUrl;
  final String description;
  final String imagePath;
  final String submittedByName;
  final String submittedByEmail;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? rejectionReason;
  final String createdAtIso;

  const PlaceSubmission({
    required this.id,
    required this.name,
    required this.address,
    required this.category,
    required this.location,
    required this.priceRange,
    required this.openHours,
    required this.mapsUrl,
    required this.description,
    required this.imagePath,
    required this.submittedByName,
    required this.submittedByEmail,
    required this.status,
    this.rejectionReason,
    required this.createdAtIso,
  });

  PlaceSubmission copyWith({
    String? status,
    String? mapsUrl,
    String? submittedByEmail,
    String? rejectionReason,
    bool clearRejectionReason = false,
  }) {
    return PlaceSubmission(
      id: id,
      name: name,
      address: address,
      category: category,
      location: location,
      priceRange: priceRange,
      openHours: openHours,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      description: description,
      imagePath: imagePath,
      submittedByName: submittedByName,
      submittedByEmail: submittedByEmail ?? this.submittedByEmail,
      status: status ?? this.status,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
      createdAtIso: createdAtIso,
    );
  }

  Restaurant toRestaurant() => Restaurant(
    name: name,
    mapsUrl: mapsUrl,
    category: category,
    priceRange: priceRange.trim().isEmpty ? 'Rp15rb - Rp35rb' : priceRange,
    location: location,
    distance: '1.5 km',
    rating: 4.7,
    imageUrl: imagePath.trim().isEmpty
        ? 'assets/images/image_09.jpg'
        : imagePath,
    address: address.trim().isEmpty ? '$location, Bandung' : address,
    openHours: openHours.trim().isEmpty ? '10.00 - 22.00 WIB' : openHours,
    description: description.trim().isEmpty
        ? 'Rekomendasi kuliner komunitas Bandung Foodies.'
        : description,
    clickCount: 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'category': category,
    'location': location,
    'priceRange': priceRange,
    'openHours': openHours,
    'mapsUrl': mapsUrl,
    'description': description,
    'imagePath': imagePath,
    'submittedByName': submittedByName,
    'submittedByEmail': submittedByEmail,
    'status': status,
    'rejectionReason': rejectionReason,
    'createdAtIso': createdAtIso,
  };

  factory PlaceSubmission.fromJson(Map<String, dynamic> json) =>
      PlaceSubmission(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
        category: (json['category'] ?? 'Sunda').toString(),
        location: (json['location'] ?? 'Dago').toString(),
        priceRange: (json['priceRange'] ?? 'Rp15rb - Rp30rb').toString(),
        openHours: (json['openHours'] ?? '10.00 - 22.00 WIB').toString(),
        mapsUrl: (json['mapsUrl'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        imagePath: (json['imagePath'] ?? '').toString(),
        submittedByName: (json['submittedByName'] ?? 'Pengguna').toString(),
        submittedByEmail: (json['submittedByEmail'] ?? '').toString(),
        status: (json['status'] ?? 'pending').toString(),
        rejectionReason: json['rejectionReason'] as String?,
        createdAtIso: (json['createdAtIso'] ?? DateTime.now().toIso8601String())
            .toString(),
      );
}

class FriendProfile {
  final String id;
  final String name;
  final String username;
  final String bio;
  final String favoriteSpot;
  final String favoriteCategory;
  final String avatarAsset;
  final String
  status; // 'friend' | 'pending_sent' | 'pending_received' | 'suggested'

  const FriendProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.bio,
    required this.favoriteSpot,
    required this.favoriteCategory,
    required this.avatarAsset,
    required this.status,
  });

  FriendProfile copyWith({String? status}) => FriendProfile(
    id: id,
    name: name,
    username: username,
    bio: bio,
    favoriteSpot: favoriteSpot,
    favoriteCategory: favoriteCategory,
    avatarAsset: avatarAsset,
    status: status ?? this.status,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'bio': bio,
    'favoriteSpot': favoriteSpot,
    'favoriteCategory': favoriteCategory,
    'avatarAsset': avatarAsset,
    'status': status,
  };

  factory FriendProfile.fromJson(Map<String, dynamic> json) => FriendProfile(
    id: (json['id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    username: (json['username'] ?? '').toString(),
    bio: (json['bio'] ?? '').toString(),
    favoriteSpot: (json['favoriteSpot'] ?? '').toString(),
    favoriteCategory: (json['favoriteCategory'] ?? 'Seblak').toString(),
    avatarAsset: (json['avatarAsset'] ?? 'assets/images/image_13.jpg')
        .toString(),
    status: (json['status'] ?? 'suggested').toString(),
  );
}

class AppStorageService {
  AppStorageService._();
  static final AppStorageService instance = AppStorageService._();

  static const _kAccountsKey = 'bf_accounts_v1';
  static const _kActiveEmailKey = 'bf_active_email_v1';
  static const _kLanguageKey = 'bf_language_v1';
  static const _kThemeKey = 'bf_theme_v1';
  static const _kNotifEnabledKey = 'bf_notif_enabled_v1';
  static const _kAutoLocationKey = 'bf_auto_location_v1';
  static const _kSubmissionsKey = 'bf_submissions_v1';
  static const _kFriendsKey = 'bf_friends_v1';
  static const _guestFavoritesKey = 'rongawi_guest_favorites_v1';
  static const _kFavoritesKey = 'bf_favorites_v1';
  static const _kTrendingKey = 'bf_trending_v1';
  static const _kRatingsKey = 'bf_ratings_v1';

  static final List<AuthAccount> _seedAccounts = [
    const AuthAccount(
      fullName: 'Raka Pratama',
      email: 'raka.foodies@bandung.id',
      phone: '081234567890',
      password: 'bandung123',
      location: 'Dago',
      bio: 'Pecinta kuliner pedas dan kopi susu gula aren di sudut kota Bandung.',
      favoriteCategory: 'Seblak',
      avatarUrl: 'assets/images/image_13.jpg',
      role: 'user',
    ),
    const AuthAccount(
      fullName: 'Admin Bandung Foodies',
      email: 'admin@bandungfoodies.id',
      phone: '081100220033',
      password: 'admin123',
      location: 'Braga',
      bio: 'Kurator resmi rekomendasi kuliner & verifikator pengajuan Bandung Foodies.',
      favoriteCategory: 'Sunda',
      avatarUrl: 'assets/images/image_14.jpg',
      role: 'admin',
    ),
  ];

  static List<PlaceSubmission> _seedSubmissions() => [
    PlaceSubmission(
      id: 'sub_1',
      name: 'Warung Nasi Teh Sari',
      address: 'Jl. Sukabirus No. 21, Bandung',
      category: 'Sunda',
      location: 'Buahbatu',
      priceRange: 'Rp15rb - Rp25rb',
      openHours: '08.00 - 20.00 WIB',
      mapsUrl: 'https://maps.google.com/?q=Sukabirus+Bandung',
      description: 'Masakan rumahan khas Sunda dengan sambal terasi dadak dan lalapan segar.',
      imagePath: 'assets/images/image_09.jpg',
      submittedByName: 'Dinda Putri',
      submittedByEmail: 'dinda.putri@bandung.id',
      status: 'pending',
      createdAtIso: DateTime.now()
          .subtract(const Duration(hours: 6))
          .toIso8601String(),
    ),
    PlaceSubmission(
      id: 'sub_2',
      name: 'Kedai Kopi Kampus',
      address: 'Jl. Dipatiukur No. 48, Bandung',
      category: 'Cafe',
      location: 'Dipatiukur',
      priceRange: 'Rp18rb - Rp35rb',
      openHours: '09.00 - 23.00 WIB',
      mapsUrl: 'https://maps.google.com/?q=Dipatiukur+Bandung',
      description:
          'Spot nugas mahasiswa dengan es kopi susu dan roti bakar klasik.',
      imagePath: 'assets/images/image_08.jpg',
      submittedByName: 'Raka Pratama',
      submittedByEmail: 'raka.foodies@bandung.id',
      status: 'approved',
      createdAtIso: DateTime.now()
          .subtract(const Duration(days: 2))
          .toIso8601String(),
    ),
    PlaceSubmission(
      id: 'sub_3',
      name: 'Bakso Pak Budi',
      address: 'Sekitar Bandung Timur',
      category: 'Bakso',
      location: 'Lembang',
      priceRange: 'Rp12rb - Rp22rb',
      openHours: '10.00 - 21.00 WIB',
      mapsUrl: '',
      description: 'Bakso urat hangat dengan kuah kaldu sapi.',
      imagePath: 'assets/images/image_11.jpg',
      submittedByName: 'Raka Pratama',
      submittedByEmail: 'raka.foodies@bandung.id',
      status: 'rejected',
      rejectionReason: 'Alamat perlu dilengkapi nomor jalan dan titik lokasi.',
      createdAtIso: DateTime.now()
          .subtract(const Duration(days: 5))
          .toIso8601String(),
    ),
  ];

  static final List<FriendProfile> _seedFriends = [
    const FriendProfile(
      id: 'fr_1',
      name: 'Dinda Putri',
      username: '@dindakuliner',
      bio: 'Suka berburu kuliner Sunda autentik dan warung makan murah di Bandung Selatan.',
      favoriteSpot: 'Warung Nasi Ibu Imas',
      favoriteCategory: 'Sunda',
      avatarAsset: 'assets/images/image_14.jpg',
      status: 'friend',
    ),
    const FriendProfile(
      id: 'fr_2',
      name: 'Rizky Pratama',
      username: '@rizkyjajan',
      bio: 'Penggemar berat seblak level pedas dan bakso cuanki pinggir jalan.',
      favoriteSpot: 'Bakso Cuanki Serayu',
      favoriteCategory: 'Bakso',
      avatarAsset: 'assets/images/image_13.jpg',
      status: 'friend',
    ),
    const FriendProfile(
      id: 'fr_3',
      name: 'Salsa Nabila',
      username: '@salsangopi',
      bio: 'Selalu cari coffee shop estetik yang nyaman buat kerja remote di Dago & Braga.',
      favoriteSpot: 'Kopi Toko Djawa',
      favoriteCategory: 'Cafe',
      avatarAsset: 'assets/images/image_14.jpg',
      status: 'pending_received',
    ),
    const FriendProfile(
      id: 'fr_4',
      name: 'Andi Saputra',
      username: '@andikuliner',
      bio: 'Reviewer mie yamin manis dan tempat makan legend sejak zaman kuliah.',
      favoriteSpot: 'Mie Ayam Cipaganti',
      favoriteCategory: 'Mie Ayam',
      avatarAsset: 'assets/images/image_13.jpg',
      status: 'suggested',
    ),
    const FriendProfile(
      id: 'fr_5',
      name: 'Bima Pratama',
      username: '@bimafoodhunt',
      bio: 'Paling semangat nyobain tempat seblak baru yang lagi viral di TikTok.',
      favoriteSpot: 'Seblak Mercon Bandung',
      favoriteCategory: 'Seblak',
      avatarAsset: 'assets/images/image_13.jpg',
      status: 'suggested',
    ),
    const FriendProfile(
      id: 'fr_6',
      name: 'Nadia Putri',
      username: '@nadiabdg',
      bio: 'Pecinta pastry, matcha latte, dan brunch santai di akhir pekan.',
      favoriteSpot: 'Sejiwa Coffee',
      favoriteCategory: 'Cafe',
      avatarAsset: 'assets/images/image_14.jpg',
      status: 'suggested',
    ),
  ];

  static List<FavoriteRecord> _seedFavorites() {
    final now = DateTime.now().toIso8601String();
    return dummyRestaurants
        .take(3)
        .map(
          (r) => FavoriteRecord(
            userId: 'raka.foodies@bandung.id',
            restaurantName: r.name,
            createdAt: now,
          ),
        )
        .toList();
  }

  // Hot-reload-safe lazy notifiers
  ValueNotifier<List<PlaceSubmission>>? _submissionsNotifier;
  ValueNotifier<List<PlaceSubmission>> get submissionsNotifier =>
      _submissionsNotifier ??= ValueNotifier<List<PlaceSubmission>>(
        _seedSubmissions(),
      );

  ValueNotifier<List<FriendProfile>>? _friendsNotifier;
  ValueNotifier<List<FriendProfile>> get friendsNotifier =>
      _friendsNotifier ??= ValueNotifier<List<FriendProfile>>(
        List<FriendProfile>.from(_seedFriends),
      );

  ValueNotifier<List<FavoriteRecord>>? _favoritesNotifier;
  ValueNotifier<List<FavoriteRecord>> get favoritesNotifier =>
      _favoritesNotifier ??= ValueNotifier<List<FavoriteRecord>>(
        _seedFavorites(),
      );

  ValueNotifier<List<TrendingStat>>? _trendingNotifier;
  ValueNotifier<List<TrendingStat>> get trendingNotifier =>
      _trendingNotifier ??= ValueNotifier<List<TrendingStat>>([]);

  ValueNotifier<List<RatingRecord>>? _ratingsNotifier;
  ValueNotifier<List<RatingRecord>> get ratingsNotifier =>
      _ratingsNotifier ??= ValueNotifier<List<RatingRecord>>([]);

  List<AuthAccount> _accounts = List<AuthAccount>.from(_seedAccounts);
  SharedPreferences? _prefs;
  bool _initialized = false;

  RongawiCloud? cloud;
  bool get passwordProvider =>
      cloud?.auth.currentUser?.providerData.any(
        (p) => p.providerId == 'password',
      ) ??
      UserProfileData.currentUser.password.isNotEmpty;
  Future<void> init({bool firebase = false}) async {
    if (firebase) {
      _applyGuestMode();
      _prefs = await SharedPreferences.getInstance();
      final user = UserProfileData.currentUser;
      user.theme = _prefs!.getString(_kThemeKey) ?? 'Light';
      user.language = _prefs!.getString(_kLanguageKey) ?? 'Indonesia';
      user.notificationsEnabled = _prefs!.getBool(_kNotifEnabledKey) ?? true;
      user.autoLocation = _prefs!.getBool(_kAutoLocationKey) ?? false;
      restoreGuestFavorites();
      submissionsNotifier.value = [];
      restoreGuestRatings();
      friendsNotifier.value = [];
      cloud = RongawiCloud(this);
      await cloud!.init();
      return;
    }
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;

      // 1. Load preferences (language, theme, toggles)
      final savedLang = prefs.getString(_kLanguageKey);
      final savedTheme = prefs.getString(_kThemeKey);
      final savedNotif = prefs.getBool(_kNotifEnabledKey);
      final savedAutoLoc = prefs.getBool(_kAutoLocationKey);

      final user = UserProfileData.currentUser;
      if (savedLang != null && savedLang.isNotEmpty) {
        user.language = savedLang;
      }
      if (savedTheme != null && savedTheme.isNotEmpty) {
        user.theme = savedTheme;
      }
      if (savedNotif != null) {
        user.notificationsEnabled = savedNotif;
      }
      if (savedAutoLoc != null) {
        user.autoLocation = savedAutoLoc;
      }

      // 2. Load accounts
      final accountsRaw = prefs.getString(_kAccountsKey);
      if (accountsRaw != null && accountsRaw.isNotEmpty) {
        final decoded = jsonDecode(accountsRaw) as List<dynamic>;
        _accounts = decoded
            .map((e) => AuthAccount.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        _accounts = List<AuthAccount>.from(_seedAccounts);
        await _saveAccounts();
      }

      // Ensure seeded Admin & User accounts are always present
      for (final seed in _seedAccounts) {
        final exists = _accounts.any(
          (a) => a.email.toLowerCase() == seed.email.toLowerCase(),
        );
        if (!exists) {
          _accounts.add(seed);
        }
      }

      // 3. Load active session (default Guest mode when null)
      final activeEmail = prefs.getString(_kActiveEmailKey);
      if (activeEmail != null && activeEmail.isNotEmpty) {
        final matched = _findAccountByEmail(activeEmail);
        if (matched != null) {
          _applyAccountToCurrentUser(matched, isLoggedIn: true);
        } else {
          _applyGuestMode();
        }
      } else {
        _applyGuestMode();
      }

      // 4. Load submissions & inject approved custom places into dummyRestaurants
      final submissionsRaw = prefs.getString(_kSubmissionsKey);
      if (submissionsRaw != null && submissionsRaw.isNotEmpty) {
        final decoded = jsonDecode(submissionsRaw) as List<dynamic>;
        final list = decoded
            .map((e) => PlaceSubmission.fromJson(e as Map<String, dynamic>))
            .toList();
        submissionsNotifier.value = list;
      } else {
        submissionsNotifier.value = _seedSubmissions();
        await _saveSubmissions();
      }
      _syncApprovedSubmissionsToCatalog();

      // 5. Load friends
      final friendsRaw = prefs.getString(_kFriendsKey);
      if (friendsRaw != null && friendsRaw.isNotEmpty) {
        final decoded = jsonDecode(friendsRaw) as List<dynamic>;
        friendsNotifier.value = decoded
            .map((e) => FriendProfile.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        friendsNotifier.value = List<FriendProfile>.from(_seedFriends);
        await _saveFriends();
      }

      // 6. Load favorites (koleksi `favorites`)
      final favsRaw = prefs.getString(_kFavoritesKey);
      if (favsRaw != null && favsRaw.isNotEmpty) {
        final decoded = jsonDecode(favsRaw) as List<dynamic>;
        favoritesNotifier.value = decoded
            .map((e) => FavoriteRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        favoritesNotifier.value = _seedFavorites();
        await _saveFavorites();
      }

      // 7. Load trending stats (koleksi `trending` / `category_stats`)
      final trendingRaw = prefs.getString(_kTrendingKey);
      if (trendingRaw != null && trendingRaw.isNotEmpty) {
        final decoded = jsonDecode(trendingRaw) as List<dynamic>;
        final stats = decoded
            .map((e) => TrendingStat.fromJson(e as Map<String, dynamic>))
            .toList();
        trendingNotifier.value = stats;
        _syncClickCountsToCatalog(stats);
      }

      // 8. Load ratings (koleksi `ratings`)
      final ratingsRaw = prefs.getString(_kRatingsKey);
      if (ratingsRaw != null && ratingsRaw.isNotEmpty) {
        final decoded = jsonDecode(ratingsRaw) as List<dynamic>;
        final ratings = decoded
            .map((e) => RatingRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        ratingsNotifier.value = ratings;
        _syncRatingsToCatalog(ratings);
      }

      _initialized = true;
      UserProfileData.notifySettingsChanged();
    } catch (_) {
      // Gracefully keep seeded in-memory defaults in tests or restricted environments.
    }
  }

  AuthAccount? _findAccountByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final acc in _accounts) {
      if (acc.email.toLowerCase() == normalized) return acc;
    }
    return null;
  }

  void _applyAccountToCurrentUser(
    AuthAccount account, {
    required bool isLoggedIn,
  }) {
    final user = UserProfileData.currentUser;
    user.fullName = account.fullName;
    user.email = account.email;
    user.phone = account.phone;
    user.password = account.password;
    user.location = account.location;
    user.bio = account.bio;
    user.favoriteCategory = account.favoriteCategory;
    user.avatarUrl = account.avatarUrl;
    user.uploadedFileName = account.uploadedFileName;
    user.role = isLoggedIn ? account.role : 'guest';
    user.isLoggedIn = isLoggedIn;
  }

  void _applyGuestMode() {
    final user = UserProfileData.currentUser;
    user.fullName = 'Tamu Bandung Foodies';
    user.email = '';
    user.phone = '';
    user.location = 'Dago';
    user.bio = 'Jelajahi rekomendasi kuliner terbaik di Bandung. Masuk untuk mengajukan tempat dan terhubung dengan teman kuliner.';
    user.favoriteCategory = 'Seblak';
    user.avatarUrl = '';
    user.uploadedFileName = null;
    user.role = 'guest';
    user.isLoggedIn = false;
  }

  void _syncApprovedSubmissionsToCatalog() {
    for (final sub in submissionsNotifier.value) {
      if (sub.status == 'approved') {
        _appendRestaurantIfMissing(sub);
      }
    }
  }

  void _appendRestaurantIfMissing(PlaceSubmission sub) {
    final exists = dummyRestaurants.any(
      (r) => r.name.trim().toLowerCase() == sub.name.trim().toLowerCase(),
    );
    if (!exists) {
      dummyRestaurants.add(sub.toRestaurant());
    }
  }

  Future<void> _saveAccounts() async {
    await _prefs?.setString(
      _kAccountsKey,
      jsonEncode(_accounts.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveSubmissions() async {
    await _prefs?.setString(
      _kSubmissionsKey,
      jsonEncode(submissionsNotifier.value.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveFriends() async {
    await _prefs?.setString(
      _kFriendsKey,
      jsonEncode(friendsNotifier.value.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveFavorites() async {
    await _prefs?.setString(
      _kFavoritesKey,
      jsonEncode(favoritesNotifier.value.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveTrending() async {
    await _prefs?.setString(
      _kTrendingKey,
      jsonEncode(trendingNotifier.value.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveRatings() async {
    await _prefs?.setString(
      _kRatingsKey,
      jsonEncode(ratingsNotifier.value.map((e) => e.toJson()).toList()),
    );
  }

  void _syncRatingsToCatalog(List<RatingRecord> ratings) {
    for (var i = 0; i < dummyRestaurants.length; i++) {
      final rest = dummyRestaurants[i];
      final target = rest.name.trim().toLowerCase();
      final matched = ratings
          .where((r) => r.targetKey.trim().toLowerCase() == target)
          .toList();
      if (matched.isNotEmpty) {
        final sum = matched.fold<double>(0, (acc, r) => acc + r.rating);
        final avg = ((rest.rating * 5) + sum) / (5 + matched.length);
        final rounded = double.parse(avg.toStringAsFixed(1));
        dummyRestaurants[i] = rest.copyWith(rating: rounded);
      }
    }
  }

  void _syncClickCountsToCatalog(List<TrendingStat> stats) {
    final map = {
      for (final s in stats) s.restaurantName.toLowerCase(): s.clickCount,
    };
    for (var i = 0; i < dummyRestaurants.length; i++) {
      final count = map[dummyRestaurants[i].name.toLowerCase()];
      if (count != null && count != dummyRestaurants[i].clickCount) {
        dummyRestaurants[i] = dummyRestaurants[i].copyWith(clickCount: count);
      }
    }
  }

  String get _activeUserId {
    if (cloud != null) return cloud!.auth.currentUser?.uid ?? "guest";
    final user = UserProfileData.currentUser;
    if (user.isLoggedIn && user.email.trim().isNotEmpty) {
      return user.email.trim().toLowerCase();
    }
    return 'guest';
  }

  // -------------------- FAVORITES & TRENDING --------------------

  static const _guestRatingsKey = 'rongawi_guest_ratings_v1';
  void restoreGuestRatings() {
    final rows = _prefs?.getStringList(_guestRatingsKey) ?? const <String>[];
    ratingsNotifier.value = [
      for (final row in rows) RatingRecord.fromJson(jsonDecode(row)),
    ];
  }

  void resetCloudSession() {
    _applyGuestMode();
    restoreGuestFavorites();
    restoreGuestRatings();
  }

  void restoreGuestFavorites() {
    final rows = _prefs?.getStringList(_guestFavoritesKey) ?? const <String>[];
    favoritesNotifier.value = [
      for (final name in rows)
        FavoriteRecord(userId: 'guest', restaurantName: name, createdAt: ''),
    ];
  }

  bool isFavorite(String restaurantName) {
    final uid = _activeUserId;
    final target = restaurantName.trim().toLowerCase();
    return favoritesNotifier.value.any(
      (f) => f.userId == uid && f.restaurantName.trim().toLowerCase() == target,
    );
  }

  int get currentUserFavoriteCount {
    final uid = _activeUserId;
    return favoritesNotifier.value.where((f) => f.userId == uid).length;
  }

  List<Restaurant> getFavoriteRestaurants() {
    final uid = _activeUserId;
    final names = favoritesNotifier.value
        .where((f) => f.userId == uid)
        .map((f) => f.restaurantName.trim().toLowerCase())
        .toSet();
    return (cloud == null ? dummyRestaurants : ClickTracker.restaurants)
        .where((r) => names.contains(r.name.trim().toLowerCase()))
        .toList();
  }

  Future<void> toggleFavorite(String restaurantName) async {
    if (cloud != null && _activeUserId != "guest") {
      return cloud!.favorite(restaurantName, isFavorite(restaurantName));
    }
    final uid = _activeUserId;
    final target = restaurantName.trim().toLowerCase();
    final current = List<FavoriteRecord>.from(favoritesNotifier.value);
    final idx = current.indexWhere(
      (f) => f.userId == uid && f.restaurantName.trim().toLowerCase() == target,
    );
    if (idx >= 0) {
      current.removeAt(idx);
    } else {
      current.insert(
        0,
        FavoriteRecord(
          userId: uid,
          restaurantName: restaurantName,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
    }
    final previous = favoritesNotifier.value;
    favoritesNotifier.value = current;
    try {
      if (uid == 'guest') {
        final ok = await _prefs?.setStringList(_guestFavoritesKey, [
          for (final record in current)
            if (record.userId == 'guest') record.restaurantName,
        ]);
        if (ok == false) throw StateError('Gagal menyimpan favorit');
      }
      if (cloud == null) await _saveFavorites();
    } catch (_) {
      if (identical(favoritesNotifier.value, current)) {
        favoritesNotifier.value = previous;
      }
      rethrow;
    }
  }

  // -------------------- RATINGS (BAGIAN ORANG 2) --------------------

  RatingRecord? getUserRatingRecord(String targetKey) {
    final uid = _activeUserId;
    final target = targetKey.trim().toLowerCase();
    for (final r in ratingsNotifier.value) {
      if (r.userId == uid && r.targetKey.trim().toLowerCase() == target) {
        return r;
      }
    }
    return null;
  }

  double? getUserRating(String targetKey) =>
      getUserRatingRecord(targetKey)?.rating;

  List<RatingRecord> getRatingsFor(String targetKey) {
    final target = targetKey.trim().toLowerCase();
    return ratingsNotifier.value
        .where((r) => r.targetKey.trim().toLowerCase() == target)
        .toList();
  }

  double getEffectiveRating(
    String targetKey,
    double baseRating, {
    int baseWeight = 5,
  }) {
    if (targetKey.startsWith('menu:')) baseWeight = 0;
    final matched = getRatingsFor(targetKey);
    if (matched.isEmpty) return baseRating;
    final sum = matched.fold<double>(0, (acc, r) => acc + r.rating);
    final avg =
        ((baseRating * baseWeight) + sum) / (baseWeight + matched.length);
    return double.parse(avg.toStringAsFixed(1));
  }

  int getRatingCount(String targetKey, {int baseCount = 5}) {
    return baseCount + getRatingsFor(targetKey).length;
  }

  Future<double> submitRating({
    required String targetKey,
    required double rating,
    String note = '',
    double? baseRating,
  }) async {
    final uid = _activeUserId;
    final userName = UserProfileData.currentUser.isLoggedIn
        ? UserProfileData.currentUser.fullName
        : 'Tamu Bandung Foodies';
    final target = targetKey.trim().toLowerCase();
    final nowIso = DateTime.now().toIso8601String();
    final clamped = rating.clamp(1.0, 5.0);

    final current = List<RatingRecord>.from(ratingsNotifier.value);
    final idx = current.indexWhere(
      (r) => r.userId == uid && r.targetKey.trim().toLowerCase() == target,
    );
    final record = RatingRecord(
      userId: uid,
      userName: userName,
      targetKey: targetKey.trim(),
      rating: clamped,
      note: note.trim(),
      updatedAt: nowIso,
    );

    if (idx >= 0) {
      current[idx] = record;
    } else {
      current.insert(0, record);
    }

    if (cloud != null && UserProfileData.currentUser.isLoggedIn) {
      await cloud!.rate(record);
      return getEffectiveRating(targetKey, baseRating ?? clamped);
    }
    ratingsNotifier.value = current;
    if (cloud != null) {
      await _prefs?.setStringList(_guestRatingsKey, [
        for (final r in current)
          if (r.userId == 'guest') jsonEncode(r.toJson()),
      ]);
      return getEffectiveRating(targetKey, baseRating ?? clamped);
    }
    await _saveRatings();

    // Update effective rating in dummyRestaurants catalog if this is a restaurant
    double effective = clamped;
    final restIdx = dummyRestaurants.indexWhere(
      (r) => r.name.trim().toLowerCase() == target,
    );
    if (restIdx >= 0) {
      final base = baseRating ?? dummyRestaurants[restIdx].rating;
      effective = getEffectiveRating(targetKey, base);
      dummyRestaurants[restIdx] = dummyRestaurants[restIdx].copyWith(
        rating: effective,
      );
    } else if (baseRating != null) {
      effective = getEffectiveRating(targetKey, baseRating);
    }

    return effective;
  }

  Future<void> recordRestaurantClick(Restaurant restaurant) async {
    final nowIso = DateTime.now().toIso8601String();
    final target = restaurant.name.trim().toLowerCase();
    final current = List<TrendingStat>.from(trendingNotifier.value);
    final idx = current.indexWhere(
      (s) => s.restaurantName.trim().toLowerCase() == target,
    );
    final int nextCount;
    if (idx >= 0) {
      nextCount = current[idx].clickCount + 1;
      current[idx] = current[idx].copyWith(
        clickCount: nextCount,
        lastClickedAt: nowIso,
      );
    } else {
      nextCount = restaurant.clickCount + 1;
      current.add(
        TrendingStat(
          restaurantName: restaurant.name,
          category: restaurant.category,
          clickCount: nextCount,
          lastClickedAt: nowIso,
        ),
      );
    }
    trendingNotifier.value = current;

    final catIdx = dummyRestaurants.indexWhere(
      (r) => r.name.trim().toLowerCase() == target,
    );
    if (catIdx >= 0) {
      dummyRestaurants[catIdx] = dummyRestaurants[catIdx].copyWith(
        clickCount: nextCount,
      );
    }
    await _saveTrending();
  }

  // -------------------- AUTH & PROFILE --------------------

  Future<void> persistCurrentUser() async {
    final user = UserProfileData.currentUser;
    await _prefs?.setString(_kLanguageKey, user.language);
    await _prefs?.setString(_kThemeKey, user.theme);
    await _prefs?.setBool(_kNotifEnabledKey, user.notificationsEnabled);
    await _prefs?.setBool(_kAutoLocationKey, user.autoLocation);
    if (cloud != null) {
      if (user.isLoggedIn) await cloud!.saveProfile();
      return;
    }

    if (user.isLoggedIn && user.email.trim().isNotEmpty) {
      final idx = _accounts.indexWhere(
        (a) => a.email.toLowerCase() == user.email.trim().toLowerCase(),
      );
      final updated = AuthAccount(
        fullName: user.fullName,
        email: user.email.trim(),
        phone: user.phone,
        password: user.password,
        location: user.location,
        bio: user.bio,
        favoriteCategory: user.favoriteCategory,
        avatarUrl: user.avatarUrl,
        uploadedFileName: user.uploadedFileName,
        role: user.role == 'admin' ? 'admin' : 'user',
      );
      if (idx >= 0) {
        _accounts[idx] = updated;
      } else {
        _accounts.add(updated);
      }
      await _saveAccounts();
      await _prefs?.setString(_kActiveEmailKey, updated.email);
    }
    UserProfileData.notifySettingsChanged();
  }

  Future<(bool ok, String message)> login(
    String email,
    String password, {
    bool remember = true,
  }) async {
    if (cloud != null) {
      return cloud!.signIn(() async {
        await cloud!.auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      }, remember: remember);
    }
    final cleanEmail = email.trim();
    final existing = _findAccountByEmail(cleanEmail);

    if (existing != null) {
      if (existing.password.isEmpty || existing.password != password) {
        return (
          false,
          UserProfileData.tr(
            'Password tidak sesuai dengan akun yang terdaftar.',
            'Incorrect password for this account.',
            'Password teu cocok sareng akun anu kadaptar.',
          ),
        );
      }
      _applyAccountToCurrentUser(existing, isLoggedIn: true);
      await _prefs?.setString(_kActiveEmailKey, existing.email);
      UserProfileData.notifySettingsChanged();
      return (true, 'OK');
    }

    return (
      false,
      UserProfileData.tr(
        'Akun belum terdaftar. Silakan daftar dahulu.',
        'Account not found. Please register first.',
        'Akun teu acan kadaptar. Mangga daptar heula.',
      ),
    );
  }

  Future<void> loginWithGoogle({
    required String name,
    required String email,
    required String avatar,
  }) async {
    final previous = _findAccountByEmail(email);
    if (previous != null) {
      if (previous.role != 'user' || previous.password.isNotEmpty) {
        throw StateError(
          'Gunakan password untuk masuk ke akun yang sudah ada.',
        );
      }
      _applyAccountToCurrentUser(previous, isLoggedIn: true);
      await _prefs?.setString(_kActiveEmailKey, previous.email);
      UserProfileData.notifySettingsChanged();
      return;
    }
    final account = AuthAccount(
      fullName: name,
      email: email.trim(),
      phone: '',
      password: '',
      location: 'Dago',
      bio: '',
      favoriteCategory: 'Seblak',
      avatarUrl: avatar,
      role: 'user',
    );
    _accounts.add(account);
    await _saveAccounts();
    _applyAccountToCurrentUser(account, isLoggedIn: true);
    await _prefs?.setString(_kActiveEmailKey, account.email);
    UserProfileData.notifySettingsChanged();
  }

  Future<(bool ok, String message)> register({
    required String fullName,
    required String email,
    required String phone,
    required String location,
    required String password,
  }) async {
    if (cloud != null) {
      return cloud!.signIn(
        () async {
          await cloud!.auth.createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
        },
        initial: {
          'fullName': fullName.trim(),
          'phone': phone.trim(),
          'location': location,
        },
      );
    }
    final cleanEmail = email.trim();
    if (_findAccountByEmail(cleanEmail) != null) {
      return (
        false,
        UserProfileData.tr(
          'Email sudah terdaftar. Silakan masuk melalui halaman Login.',
          'This email is already registered. Please sign in instead.',
          'Email parantos kadaptar. Mangga lebet ngalangkungan Login.',
        ),
      );
    }

    final account = AuthAccount(
      fullName: fullName.trim(),
      email: cleanEmail,
      phone: phone.trim(),
      password: password,
      location: location,
      bio: 'Pecinta kuliner baru di Bandung Foodies.',
      favoriteCategory: 'Seblak',
      avatarUrl: '',
      role: 'user',
    );
    _accounts.add(account);
    await _saveAccounts();
    _applyAccountToCurrentUser(account, isLoggedIn: true);
    await _prefs?.setString(_kActiveEmailKey, account.email);
    UserProfileData.notifySettingsChanged();
    return (true, 'OK');
  }

  Future<void> logout() async {
    if (cloud != null) await cloud!.logout();
    _applyGuestMode();
    await _prefs?.remove(_kActiveEmailKey);
    UserProfileData.notifySettingsChanged();
  }

  Future<void> deleteCurrentAccount() async {
    if (cloud != null) {
      await cloud!.logout(delete: true);
      _applyGuestMode();
      return;
    }
    final email = UserProfileData.currentUser.email.trim().toLowerCase();
    // Keep seeded admin account recoverable unless explicitly needed, remove user
    _accounts.removeWhere((a) => a.email.toLowerCase() == email);
    await _saveAccounts();
    await logout();
  }

  bool requiresPassword(String email) {
    final existing = _findAccountByEmail(email);
    return existing != null &&
        (existing.role != 'user' || existing.password.isNotEmpty);
  }

  bool emailTaken(String email) =>
      email.trim().toLowerCase() != _activeUserId &&
      _findAccountByEmail(email) != null;

  Future<void> updateEmail(String newEmail) async {
    if (cloud != null) {
      return cloud!.account.verifyBeforeUpdateEmail(newEmail.trim());
    }
    final user = UserProfileData.currentUser;
    final oldEmail = user.email.trim().toLowerCase();
    final cleanNew = newEmail.trim();
    if (!user.isLoggedIn || cleanNew.isEmpty || emailTaken(cleanNew)) {
      throw StateError('Email tidak tersedia');
    }
    submissionsNotifier.value = [
      for (final entry in submissionsNotifier.value)
        if (entry.submittedByEmail.trim().toLowerCase() == oldEmail)
          entry.copyWith(submittedByEmail: cleanNew)
        else
          entry,
    ];
    await _saveSubmissions();
    final idx = _accounts.indexWhere((a) => a.email.toLowerCase() == oldEmail);
    user.email = cleanNew;
    if (idx >= 0) {
      _accounts[idx] = _accounts[idx].copyWith(email: cleanNew);
      await _saveAccounts();
    }
    await _prefs?.setString(_kActiveEmailKey, cleanNew);
    UserProfileData.notifySettingsChanged();
  }

  Future<void> updatePhone(String newPhone) async {
    UserProfileData.currentUser.phone = newPhone.trim();
    await persistCurrentUser();
  }

  Future<void> updatePassword(String newPassword) async {
    if (cloud != null) return cloud!.account.updatePassword(newPassword);
    UserProfileData.currentUser.password = newPassword;
    await persistCurrentUser();
  }

  // -------------------- SUBMISSIONS & ADMIN --------------------

  List<PlaceSubmission> get mySubmissions =>
      cloud != null &&
          UserProfileData.currentUser.isLoggedIn &&
          !UserProfileData.currentUser.isAdmin
      ? submissionsNotifier.value
      : !UserProfileData.currentUser.isLoggedIn
      ? []
      : submissionsNotifier.value
            .where(
              (s) =>
                  s.submittedByEmail.trim().toLowerCase() ==
                  UserProfileData.currentUser.email.trim().toLowerCase(),
            )
            .toList();

  void _requireAdmin() {
    if (!UserProfileData.currentUser.isAdmin) {
      throw StateError('Akses admin diperlukan');
    }
  }

  Future<void> submitPlace(PlaceSubmission submission) async {
    if (cloud != null) return cloud!.submit(submission);
    if (!UserProfileData.currentUser.isLoggedIn ||
        submission.submittedByEmail.trim().toLowerCase() != _activeUserId ||
        submission.status != 'pending') {
      throw StateError(
        'Pengajuan harus memakai akun aktif dan menunggu verifikasi',
      );
    }
    final next = [submission, ...submissionsNotifier.value];
    submissionsNotifier.value = next;
    await _saveSubmissions();
    await NotificationService.instance.showNotification(
      title: UserProfileData.tr(
        'Pengajuan Terkirim',
        'Submission Sent',
        'Pangajuan Kakirim',
      ),
      body: UserProfileData.tr(
        '${submission.name} sedang menunggu verifikasi admin.',
        '${submission.name} is awaiting admin verification.',
        '${submission.name} nuju ngantosan vérifikasi admin.',
      ),
    );
  }

  Future<void> publishDirectlyAsAdmin(PlaceSubmission submission) async {
    _requireAdmin();
    if (cloud != null) return cloud!.submit(submission, direct: true);
    final approved = submission.copyWith(
      status: 'approved',
      clearRejectionReason: true,
    );
    submissionsNotifier.value = [approved, ...submissionsNotifier.value];
    _appendRestaurantIfMissing(approved);
    await _saveSubmissions();
    UserProfileData.notifySettingsChanged();
    await NotificationService.instance.showNotification(
      title: UserProfileData.tr(
        'Tempat Makan Tayang',
        'Place Published',
        'Tempat Tuang Tayang',
      ),
      body: '${approved.name} berhasil ditambahkan ke katalog Bandung Foodies.',
    );
  }

  Future<void> updateSubmissionPin(String id, String mapsUrl) async {
    _requireAdmin();
    if (cloud != null) {
      return cloud!.submissions.doc(id).update({'mapsUrl': mapsUrl});
    }
    submissionsNotifier.value = [
      for (final sub in submissionsNotifier.value)
        if (sub.id == id && sub.status == 'pending')
          sub.copyWith(mapsUrl: mapsUrl)
        else
          sub,
    ];
    await _saveSubmissions();
  }

  Future<void> approveSubmission(String id) async {
    _requireAdmin();
    if (cloud != null) return cloud!.decide(id);
    PlaceSubmission? target;
    final next = submissionsNotifier.value.map((sub) {
      if (sub.id == id && sub.status == 'pending') {
        final updated = sub.copyWith(
          status: 'approved',
          clearRejectionReason: true,
        );
        target = updated;
        return updated;
      }
      return sub;
    }).toList();
    submissionsNotifier.value = next;
    if (target != null) {
      _appendRestaurantIfMissing(target!);
    }
    await _saveSubmissions();
    UserProfileData.notifySettingsChanged();
    if (target != null) {
      await NotificationService.instance.showNotification(
        title: UserProfileData.tr(
          'Pengajuan Disetujui',
          'Submission Approved',
          'Pangajuan Disatujuan',
        ),
        body: '${target!.name} sekarang tampil di katalog Bandung Foodies!',
      );
    }
  }

  Future<void> rejectSubmission(String id, String reason) async {
    _requireAdmin();
    PlaceSubmission? target;
    final cleanReason = reason.trim().isEmpty
        ? 'Data belum lengkap, silakan perbarui dan ajukan kembali.'
        : reason.trim();
    if (cloud != null) return cloud!.decide(id, rejection: cleanReason);
    final next = submissionsNotifier.value.map((sub) {
      if (sub.id == id && sub.status == 'pending') {
        final updated = sub.copyWith(
          status: 'rejected',
          rejectionReason: cleanReason,
        );
        target = updated;
        return updated;
      }
      return sub;
    }).toList();
    submissionsNotifier.value = next;
    await _saveSubmissions();
    if (target != null) {
      await NotificationService.instance.showNotification(
        title: UserProfileData.tr(
          'Pengajuan Ditolak',
          'Submission Rejected',
          'Pangajuan Ditolak',
        ),
        body: '${target!.name}: $cleanReason',
      );
    }
  }

  // -------------------- FRIENDS --------------------

  Future<void> _updateFriendStatus(String id, String status) async {
    if (cloud != null) return cloud!.friendship(id, status);
    friendsNotifier.value = friendsNotifier.value
        .map((f) => f.id == id ? f.copyWith(status: status) : f)
        .toList();
    await _saveFriends();
  }

  Future<void> sendFriendRequest(String id) =>
      _updateFriendStatus(id, 'pending_sent');

  Future<void> cancelFriendRequest(String id) =>
      _updateFriendStatus(id, 'suggested');

  Future<void> declineFriendRequest(String id) =>
      _updateFriendStatus(id, 'suggested');

  Future<void> removeFriend(String id) => _updateFriendStatus(id, 'suggested');

  Future<void> acceptFriendRequest(String id) async {
    if (cloud != null) return cloud!.friendship(id, 'friend');
    FriendProfile? target;
    friendsNotifier.value = friendsNotifier.value.map((f) {
      if (f.id == id) {
        target = f.copyWith(status: 'friend');
        return target!;
      }
      return f;
    }).toList();
    await _saveFriends();
    if (target != null) {
      await NotificationService.instance.showNotification(
        title: UserProfileData.tr(
          'Teman Baru!',
          'New Friend!',
          'Réncang Énggal!',
        ),
        body: '${target!.name} sekarang terhubung sebagai teman kuliner kamu.',
      );
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _accounts = List<AuthAccount>.from(_seedAccounts);
    submissionsNotifier.value = _seedSubmissions();
    friendsNotifier.value = List<FriendProfile>.from(_seedFriends);
    favoritesNotifier.value = _seedFavorites();
    trendingNotifier.value = [];
    ratingsNotifier.value = [];
  }
}
