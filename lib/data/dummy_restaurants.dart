class Restaurant {
  final String name;
  final String category;
  final String priceRange;
  final String location;
  final String distance;
  final double rating;
  final String imageUrl;
  final String address;
  final String openHours;
  final String description;
  final int clickCount;
  final double? latitude;
  final double? longitude;
  final String mapsUrl;
  final List<Map<String, String>> menu;
  final List<String> gallery;

  const Restaurant({
    required this.name,
    required this.category,
    required this.priceRange,
    required this.location,
    required this.distance,
    required this.rating,
    required this.imageUrl,
    this.address = 'Bandung, Jawa Barat',
    this.openHours = '10.00 - 22.00 WIB',
    this.description = 'Tempat makan rekomendasi di kawasan Bandung.',
    this.clickCount = 0,
    this.latitude,
    this.longitude,
    this.mapsUrl = '',
    this.menu = const [],
    this.gallery = const [],
  });

  Restaurant copyWith({
    String? name,
    String? category,
    String? priceRange,
    String? location,
    String? distance,
    double? rating,
    String? imageUrl,
    String? address,
    String? openHours,
    String? description,
    int? clickCount,
    double? latitude,
    double? longitude,
    String? mapsUrl,
  }) => Restaurant(
    name: name ?? this.name,
    category: category ?? this.category,
    priceRange: priceRange ?? this.priceRange,
    location: location ?? this.location,
    distance: distance ?? this.distance,
    rating: rating ?? this.rating,
    imageUrl: imageUrl ?? this.imageUrl,
    address: address ?? this.address,
    openHours: openHours ?? this.openHours,
    description: description ?? this.description,
    clickCount: clickCount ?? this.clickCount,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    mapsUrl: mapsUrl ?? this.mapsUrl,
    menu: menu,
    gallery: gallery,
  );

  Map<String, dynamic> toJson() => {
    if (menu.isNotEmpty) 'menu': menu,
    if (gallery.isNotEmpty) 'gallery': gallery,
    'name': name,
    'category': category,
    'priceRange': priceRange,
    'location': location,
    'distance': distance,
    'rating': rating,
    'imageUrl': imageUrl,
    'address': address,
    'openHours': openHours,
    'description': description,
    'clickCount': clickCount,
    if (latitude != null && longitude != null) ...{
      'latitude': latitude,
      'longitude': longitude,
    },
    if (mapsUrl.isNotEmpty) 'mapsUrl': mapsUrl,
  };

  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
    menu: [
      if (json['menu'] is List)
        for (final m in (json['menu'] as List).whereType<Map>())
          if (m['name'] is String)
            {
              for (final k in m.keys.whereType<String>())
                if (m[k] != null) k: m[k].toString(),
            },
    ],
    gallery: [
      if (json['gallery'] is List)
        ...(json['gallery'] as List).whereType<String>(),
    ],
    latitude: double.tryParse('${json['latitude'] ?? json['lat']}'),
    longitude: double.tryParse(
      '${json['longitude'] ?? json['lng'] ?? json['lon']}',
    ),
    mapsUrl: (json['mapsUrl'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    category: (json['category'] ?? 'Sunda').toString(),
    priceRange: (json['priceRange'] ?? 'Rp15rb - Rp30rb').toString(),
    location: (json['location'] ?? 'Bandung').toString(),
    distance: (json['distance'] ?? '1.0 km').toString(),
    rating: (json['rating'] is num)
        ? (json['rating'] as num).toDouble()
        : double.tryParse('${json['rating']}') ?? 4.5,
    imageUrl: (json['imageUrl'] ?? '').toString(),
    address: (json['address'] ?? 'Bandung, Jawa Barat').toString(),
    openHours: (json['openHours'] ?? '10.00 - 22.00 WIB').toString(),
    description:
        (json['description'] ?? 'Tempat makan rekomendasi di kawasan Bandung.')
            .toString(),
    clickCount: (json['clickCount'] is int)
        ? json['clickCount'] as int
        : int.tryParse('${json['clickCount']}') ?? 0,
  );
}

final List<String> kategoriKuliner = [
  'Semua',
  'Seblak',
  'Bakso',
  'Mie Ayam',
  'Cafe',
  'Sunda',
];

final List<String> lokasiBandung = [
  'Semua Lokasi',
  'Dago',
  'Braga',
  'Dipatiukur',
  'Buahbatu',
  'Lembang',
];

final List<Restaurant> dummyRestaurants = [
  const Restaurant(
    name: 'Seblak Mercon Bandung',
    category: 'Seblak',
    priceRange: 'Rp15rb - Rp30rb',
    location: 'Dago',
    distance: '1.2 km',
    rating: 4.8,
    imageUrl: 'assets/images/image_07.jpg',
    address: 'Jl. Ir. H. Juanda No. 112, Dago, Bandung',
    openHours: '10.00 - 22.00 WIB',
    description: 'Seblak khas Bandung dengan kuah kencur pedas dan pilihan topping lengkap.',
  ),
  const Restaurant(
    name: 'Bakso Cuanki Serayu',
    category: 'Bakso',
    priceRange: 'Rp15rb - Rp28rb',
    location: 'Braga',
    distance: '1.8 km',
    rating: 4.9,
    imageUrl: 'assets/images/image_11.jpg',
    address: 'Jl. Serayu No. 2, Cihapit, Bandung',
    openHours: '11.00 - 19.00 WIB',
    description: 'Bakso cuanki legendaris di Bandung dengan kuah kaldu gurih dan batagor renyah.',
  ),
  const Restaurant(
    name: 'Kopi Toko Djawa',
    category: 'Cafe',
    priceRange: 'Rp20rb - Rp45rb',
    location: 'Braga',
    distance: '2.4 km',
    rating: 4.7,
    imageUrl: 'assets/images/image_08.jpg',
    address: 'Jl. Braga No. 81, Braga, Bandung',
    openHours: '08.00 - 22.00 WIB',
    description: 'Kedai kopi populer di Jalan Braga dengan suasana klasik dan es kopi susu gula aren.',
  ),
  const Restaurant(
    name: 'Mie Ayam Cipaganti',
    category: 'Mie Ayam',
    priceRange: 'Rp15rb - Rp25rb',
    location: 'Dipatiukur',
    distance: '2.0 km',
    rating: 4.6,
    imageUrl: 'assets/images/image_12.jpg',
    address: 'Jl. Cipaganti No. 85, Bandung',
    openHours: '08.00 - 17.00 WIB',
    description: 'Mie yamin manis dan asin khas Bandung lengkap dengan pangsit rebus dan bakso.',
  ),
  const Restaurant(
    name: 'Warung Nasi Ibu Imas',
    category: 'Sunda',
    priceRange: 'Rp25rb - Rp50rb',
    location: 'Buahbatu',
    distance: '3.1 km',
    rating: 4.8,
    imageUrl: 'assets/images/image_09.jpg',
    address: 'Jl. Balonggede No. 67, Bandung',
    openHours: '07.00 - 23.00 WIB',
    description: 'Rumah makan Sunda populer dengan ayam bakar, karedok leunca, dan sambal dadak.',
  ),
  const Restaurant(
    name: 'Sejiwa Coffee',
    category: 'Cafe',
    priceRange: 'Rp25rb - Rp55rb',
    location: 'Dipatiukur',
    distance: '0.9 km',
    rating: 4.5,
    imageUrl: 'assets/images/image_10.jpg',
    address: 'Jl. Progo No. 15, Bandung',
    openHours: '07.00 - 23.00 WIB',
    description: 'Tempat nongkrong nyaman di Bandung dengan kopi spesialti dan berbagai pastry.',
  ),
];

// Alias untuk menjaga kompatibilitas nama variabel
final List<Restaurant> dataRestaurant = dummyRestaurants;
