import 'package:material_ui/material_ui.dart';

import '../../services/app_storage_service.dart';
import '../../core/widgets/favorite_action.dart';
import '../../core/widgets/app_image.dart';
import '../../data/click_tracker.dart';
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
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AppStorageService.instance.favoritesNotifier,
          ClickTracker.version,
          AppStorageService.instance.ratingsNotifier,
        ]),
        builder: (context, _) {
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
                  UserProfileData.currentUser.isLoggedIn
                      ? 'Koleksi tempat makan favorit kamu di Bandung.'
                      : 'Favorit tamu tersimpan di perangkat ini, terpisah dari akun.',
                  UserProfileData.currentUser.isLoggedIn
                      ? 'Your collection of favorite dining spots in Bandung.'
                      : 'Guest favorites are stored on this device separately from your account.',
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
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(
                          path: item.imageUrl,
                          width: 48,
                          height: 48,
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
                            children: [
                              Flexible(
                                child: Text(
                                  '${item.priceRange} • ',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${AppStorageService.instance.getEffectiveRating(item.name, item.rating)}',
                              ),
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
                          changeFavorite(context, item.name);
                        },
                      ),
                      onTap: () {
                        ClickTracker.recordRestaurantClick(item);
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
