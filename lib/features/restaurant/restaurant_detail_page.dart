import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/fullscreen_image_viewer.dart';
import '../../core/widgets/route_choices.dart';
import '../../core/widgets/star_rating_widget.dart';
import '../../core/widgets/top_toast.dart';
import '../../data/dummy_restaurants.dart';
import '../../navigation/main_scaffold.dart';
import '../../services/app_storage_service.dart';
import '../profile/edit_profile_page.dart';
import 'menu_detail_page.dart';

class RestaurantDetailPage extends StatefulWidget {
  final Restaurant? restaurant;

  const RestaurantDetailPage({super.key, this.restaurant});

  @override
  State<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends State<RestaurantDetailPage> {
  final PageController _galleryController = PageController();
  int _currentImageIndex = 0;

  final List<String> _defaultGalleryImages = const [
    'assets/images/image_03.jpg',
    'assets/images/image_01.jpg',
    'assets/images/image_02.jpg',
  ];

  // Daftar menu dengan atribut spesifik (kalori, waktu, level, kategori)
  final List<Map<String, dynamic>> menuList = const [
    {
      'name': 'Seblak Komplit Special',
      'price': 'Rp 25.000',
      'image': 'assets/images/image_05.jpg',
      'description':
          'Seblak dengan isian kerupuk, bakso, sosis, ceker, dan telur.',
      'calories': '450 Kalori',
      'prepTime': '15 Menit',
      'spicyLevel': 'Pedas Level 3',
      'category': 'Makanan Utama',
      'isFavorite': true,
    },
    {
      'name': 'Mie Ayam Bakso Spesial',
      'price': 'Rp 20.000',
      'image': 'assets/images/image_06.jpg',
      'description':
          'Mie kenyal dengan cincangan ayam gurih dan bakso sapi asli.',
      'calories': '400 Kalori',
      'prepTime': '12 Menit',
      'category': 'Makanan Utama',
      'isFavorite': true,
    },
    {
      'name': 'Es Teh Manis',
      'price': 'Rp 5.000',
      'image': 'assets/images/image_04.jpg',
      'description': 'Minuman es teh segar manis alami.',
      'calories': '90 Kalori',
      'prepTime': '5 Menit',
      'category': 'Minuman',
      'isFavorite': false,
    },
  ];

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  List<String> _buildGallery(Restaurant place) {
    final result = <String>[];
    if (place.imageUrl.trim().isNotEmpty) {
      result.add(place.imageUrl.trim());
    }
    for (final img in _defaultGalleryImages) {
      if (!result.contains(img)) {
        result.add(img);
      }
    }
    return result;
  }

  void _openFullscreenGallery(
    BuildContext context,
    Restaurant place,
    List<String> images,
    int initialIndex,
  ) {
    FullscreenImageViewer.open(
      context,
      images: images,
      initialIndex: initialIndex,
      title: place.name,
      heroTagPrefix: 'restaurant_gallery_${place.name}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.restaurant ?? dummyRestaurants.first;
    final galleryImages = _buildGallery(place);
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          UserProfileData.tr('Detail Restoran', 'Restaurant Details'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          ValueListenableBuilder<List<FavoriteRecord>>(
            valueListenable: AppStorageService.instance.favoritesNotifier,
            builder: (context, _, _) {
              final isFav = AppStorageService.instance.isFavorite(place.name);
              return IconButton(
                tooltip: isFav
                    ? UserProfileData.tr(
                        'Hapus dari favorit',
                        'Remove from favorites',
                      )
                    : UserProfileData.tr(
                        'Tambah ke favorit',
                        'Add to favorites',
                      ),
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : null,
                ),
                onPressed: () async {
                  await AppStorageService.instance.toggleFavorite(place.name);
                  if (!context.mounted) return;
                  final nowFav = AppStorageService.instance.isFavorite(
                    place.name,
                  );
                  showTopToast(
                    context,
                    nowFav
                        ? UserProfileData.tr(
                            '${place.name} ditambahkan ke favorit',
                            '${place.name} added to favorites',
                          )
                        : UserProfileData.tr(
                            '${place.name} dihapus dari favorit',
                            '${place.name} removed from favorites',
                          ),
                    icon: nowFav ? Icons.favorite : Icons.favorite_border,
                    backgroundColor: nowFav
                        ? Colors.orange.shade700
                        : Colors.grey.shade700,
                  );
                },
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Galeri foto restoran dengan pinch-to-zoom & fullscreen viewer
            SizedBox(
              height: 240,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _galleryController,
                    itemCount: galleryImages.length,
                    onPageChanged: (index) {
                      setState(() => _currentImageIndex = index);
                    },
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => _openFullscreenGallery(
                          context,
                          place,
                          galleryImages,
                          index,
                        ),
                        child: InteractiveViewer(
                          minScale: 1.0,
                          maxScale: 3.5,
                          child: Hero(
                            tag: 'restaurant_gallery_${place.name}_$index',
                            child: AppImage(
                              path: galleryImages[index],
                              width: double.infinity,
                              height: 240,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  // Gradient halus di bawah agar indikator terbaca jelas
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 64,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Indikator jumlah foto di pojok kanan atas
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_currentImageIndex + 1} / ${galleryImages.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  // Tombol perbesar fullscreen di pojok kanan bawah
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _openFullscreenGallery(
                          context,
                          place,
                          galleryImages,
                          _currentImageIndex,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.zoom_in_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                UserProfileData.tr('Perbesar', 'Zoom'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Dot indicator galeri di tengah bawah
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: IgnorePointer(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(galleryImages.length, (index) {
                          final active = index == _currentImageIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.orange
                                  : Colors.white.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama restoran + badge rating interaktif
                  ValueListenableBuilder<List<RatingRecord>>(
                    valueListenable: AppStorageService.instance.ratingsNotifier,
                    builder: (context, _, _) {
                      final storage = AppStorageService.instance;
                      final effectiveRating = storage.getEffectiveRating(
                        place.name,
                        place.rating,
                      );
                      final ratingCount = storage.getRatingCount(place.name);
                      final userRecord = storage.getUserRatingRecord(
                        place.name,
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  place.name,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => showRatingBottomSheet(
                                  context,
                                  targetKey: place.name,
                                  title: place.name,
                                  baseRating: place.rating,
                                  isRestaurant: true,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.amber.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: Colors.amber,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        effectiveRating.toStringAsFixed(1),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '($ratingCount)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: subTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Kategori, jam buka, harga, jarak
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildMetaChip(
                                Icons.restaurant_menu,
                                place.category,
                                Colors.orange,
                              ),
                              _buildMetaChip(
                                Icons.access_time_rounded,
                                place.openHours,
                                Colors.blue,
                              ),
                              _buildMetaChip(
                                Icons.payments_outlined,
                                place.priceRange,
                                Colors.green,
                              ),
                              _buildMetaChip(
                                Icons.near_me_outlined,
                                '${place.location} • ${place.distance}',
                                Colors.deepPurple,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  place.address,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: textColor,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (place.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              place.description,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: subTextColor,
                                height: 1.45,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Kartu Beri Rating Interaktif (Bagian Orang 2)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      userRecord != null
                                          ? UserProfileData.tr(
                                              'Rating Kamu',
                                              'Your Rating',
                                            )
                                          : UserProfileData.tr(
                                              'Beri Rating Tempat Ini',
                                              'Rate This Place',
                                            ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                    if (userRecord != null)
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.orange,
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => showRatingBottomSheet(
                                          context,
                                          targetKey: place.name,
                                          title: place.name,
                                          baseRating: place.rating,
                                          isRestaurant: true,
                                        ),
                                        child: Text(
                                          UserProfileData.tr('Ubah', 'Edit'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Center(
                                  child: InteractiveStarBar(
                                    rating:
                                        userRecord?.rating.round() ?? 0,
                                    starSize: 34,
                                    onChanged: (stars) {
                                      showRatingBottomSheet(
                                        context,
                                        targetKey: place.name,
                                        title: place.name,
                                        baseRating: place.rating,
                                        isRestaurant: true,
                                        initialStars: stars,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Center(
                                  child: Text(
                                    userRecord != null
                                        ? UserProfileData.tr(
                                            'Kamu memberi ${userRecord.rating.round()} ★ (${InteractiveStarBar.labelFor(userRecord.rating.round())})',
                                            'You rated ${userRecord.rating.round()} ★ (${InteractiveStarBar.labelFor(userRecord.rating.round())})',
                                          )
                                        : UserProfileData.tr(
                                            'Ketuk bintang 1–5 untuk memberikan penilaian',
                                            'Tap 1–5 stars to leave a rating',
                                          ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: userRecord != null
                                          ? Colors.orange
                                          : subTextColor,
                                      fontWeight: userRecord != null
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (userRecord != null &&
                                    userRecord.note.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF2A2A2A)
                                          : const Color(0xFFF7F7F9),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '"${userRecord.note}"',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontStyle: FontStyle.italic,
                                        color: subTextColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  RouteChoices(
                    restaurant: place,
                    onRoute: () => MainScaffold.showRoute(context, place),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    UserProfileData.tr('Daftar Menu', 'Menu List'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: menuList.length,
                    itemBuilder: (context, index) {
                      final item = menuList[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: AppImage(
                              path: item['image'] as String,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          title: Text(
                            item['name'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                item['price'] as String,
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: subTextColor,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MenuDetailPage(
                                  name: item['name'] as String,
                                  price: item['price'] as String,
                                  image: item['image'] as String,
                                  description: item['description'] as String,
                                  calories: item['calories'] as String?,
                                  prepTime: item['prepTime'] as String?,
                                  category: item['category'] as String?,
                                  spicyLevel: item['spicyLevel'] as String?,
                                  isFavorite:
                                      (item['isFavorite'] as bool?) ?? false,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
