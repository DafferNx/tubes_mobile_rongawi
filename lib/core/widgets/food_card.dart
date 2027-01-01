import 'package:material_ui/material_ui.dart';

import '../../data/click_tracker.dart';
import '../../data/dummy_restaurants.dart';
import '../../features/profile/edit_profile_page.dart';
import '../../features/restaurant/restaurant_detail_page.dart';
import '../../services/app_storage_service.dart';
import 'app_image.dart';
import 'favorite_action.dart';
import 'star_rating_widget.dart';

class FoodCard extends StatelessWidget {
  final Restaurant restaurant;

  const FoodCard({super.key, required this.restaurant});

  @override
  Widget build(BuildContext context) {
    final item = restaurant;
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.35)
        : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;

    return GestureDetector(
      onTap: () {
        AppStorageService.instance.recordRestaurantClick(item);
        // Mencatat klik restoran & kategori ke ClickTracker (Tabel Trending + Firestore)
        ClickTracker.recordRestaurantClick(item);
        // Navigasi Mengirim Data ke Detail Restoran (Bagian Orang 2) - Modul 7
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RestaurantDetailPage(restaurant: item),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Makanan dengan Sudut Membulat (Modul 4.3)
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImage(
                  path: item.imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  fallback: Container(
                    width: double.infinity,
                    color: isDark
                        ? Colors.orange.withValues(alpha: 0.15)
                        : Colors.orange.shade50,
                    child: const Center(
                      child: Icon(
                        Icons.fastfood,
                        size: 36,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Nama Tempat Makan
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: textColor,
              ),
            ),
            const SizedBox(height: 4),

            // Rating Interaktif & Kategori/Lokasi
            ValueListenableBuilder<List<RatingRecord>>(
              valueListenable: AppStorageService.instance.ratingsNotifier,
              builder: (context, _, _) {
                final storage = AppStorageService.instance;
                final effectiveRating = storage.getEffectiveRating(
                  item.name,
                  item.rating,
                );
                return Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showRatingBottomSheet(
                        context,
                        targetKey: item.name,
                        title: item.name,
                        baseRating: item.rating,
                        isRestaurant: true,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.amber,
                            size: 16,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            effectiveRating.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '(${item.location} • ${item.distance})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),

            // Baris Bawah: Harga di Kiri & Tombol Bulat Orange di Kanan (Sesuai Referensi)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.priceRange,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: textColor,
                    ),
                  ),
                ),
                ValueListenableBuilder<List<FavoriteRecord>>(
                  valueListenable: AppStorageService.instance.favoritesNotifier,
                  builder: (context, _, _) {
                    final isFav = AppStorageService.instance.isFavorite(
                      item.name,
                    );
                    return GestureDetector(
                      onTap: () {
                        changeFavorite(context, item.name);
                      },
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.orange,
                        child: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
