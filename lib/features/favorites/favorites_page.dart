import 'package:material_ui/material_ui.dart';

import '../../services/app_storage_service.dart';
import '../profile/edit_profile_page.dart';
import '../restaurant/restaurant_detail_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        title: Text(
          UserProfileData.tr('Kuliner favorit', 'Favorite culinary'),
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
      ),
      body: ValueListenableBuilder<List<FavoriteRecord>>(
        valueListenable: AppStorageService.instance.favoritesNotifier,
        builder: (context, _, _) {
          final favoritePlaces = AppStorageService.instance
              .getFavoriteRestaurants();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
            children: [
              Text(
                UserProfileData.tr(
                  'Pilihan untuk dikunjungi lagi',
                  'Places to visit again',
                ),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              Text(
                UserProfileData.tr(
                  'Koleksi tempat makan favorit kamu di Bandung.',
                  'Your collection of favorite dining spots in Bandung.',
                ),
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              if (favoritePlaces.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        size: 48,
                        color: Colors.orange,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        UserProfileData.tr(
                          'Belum ada tempat favorit',
                          'No favorite places yet',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        UserProfileData.tr(
                          'Tekan ikon hati pada kartu kuliner untuk menyimpannya di sini.',
                          'Tap the heart icon on any food card to save it here.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final item in favoritePlaces)
                  Card(
                    color: cardColor,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: isDark
                            ? Colors.orange.withValues(alpha: 0.16)
                            : const Color(0xFFFFF2E6),
                        child: const Icon(
                          Icons.restaurant,
                          color: Colors.orange,
                        ),
                      ),
                      title: Text(
                        item.name,
                        style: TextStyle(color: textColor),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${item.category} • ${item.location}'),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${item.priceRange} • '),
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 2),
                              Text('${item.rating}'),
                            ],
                          ),
                        ],
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        tooltip: UserProfileData.tr(
                          'Hapus dari favorit',
                          'Remove from favorites',
                        ),
                        icon: const Icon(Icons.favorite, color: Colors.orange),
                        onPressed: () {
                          AppStorageService.instance.toggleFavorite(item.name);
                        },
                      ),
                      onTap: () {
                        AppStorageService.instance.recordRestaurantClick(item);
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RestaurantDetailPage(restaurant: item),
                          ),
                        );
                      },
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
