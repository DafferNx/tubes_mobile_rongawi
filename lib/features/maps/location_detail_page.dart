import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/route_choices.dart';
import '../../data/dummy_restaurants.dart';
import '../../navigation/main_scaffold.dart';
import '../../services/app_storage_service.dart';
import '../../core/widgets/favorite_action.dart';
import '../profile/edit_profile_page.dart';

class LocationDetailPage extends StatelessWidget {
  final Restaurant? restaurant;
  final VoidCallback? onRoute;
  const LocationDetailPage({super.key, this.restaurant, this.onRoute});
  @override
  Widget build(BuildContext context) {
    final item = restaurant ?? dummyRestaurants.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail tempat makan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AppImage(
              path: item.imageUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            item.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              Text('${item.category} • '),
              const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
              const SizedBox(width: 2),
              ValueListenableBuilder<List<RatingRecord>>(
                valueListenable: AppStorageService.instance.ratingsNotifier,
                builder: (_, _, _) => Text(
                  '${AppStorageService.instance.getEffectiveRating(item.name, item.rating)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(item.description),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Alamat'),
                  subtitle: Text(item.address),
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Jam buka'),
                  subtitle: Text(item.openHours),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Kisaran harga'),
                  subtitle: Text(item.priceRange),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RouteChoices(
            restaurant: item,
            onRoute: onRoute ?? () => MainScaffold.showRoute(context, item),
          ),
          ValueListenableBuilder<List<FavoriteRecord>>(
            valueListenable: AppStorageService.instance.favoritesNotifier,
            builder: (context, _, _) {
              final saved = AppStorageService.instance.isFavorite(item.name);
              return OutlinedButton.icon(
                onPressed: () =>
                    changeFavorite(context, item.name, feedback: true),
                icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
                label: Text(
                  saved
                      ? UserProfileData.tr(
                          'Hapus dari favorit',
                          'Remove from favorites',
                        )
                      : UserProfileData.tr(
                          'Simpan ke favorit',
                          'Save to favorites',
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
