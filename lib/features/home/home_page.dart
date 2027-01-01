import 'package:material_ui/material_ui.dart';

import '../../navigation/main_scaffold.dart';
import '../../services/app_storage_service.dart';
import '../../services/notification_service.dart';
import '../community/submission_history_page.dart';

import '../../core/widgets/food_card.dart';
import '../../data/click_tracker.dart';
import '../../data/dummy_restaurants.dart';
import '../profile/edit_profile_page.dart';
import '../restaurant/restaurant_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedCategory = 'Semua';
  bool get _notificationsEnabled =>
      UserProfileData.currentUser.notificationsEnabled;

  void _showLocationPicker(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final textColor = isDark ? Colors.white : Colors.black87;
    final options = lokasiBandung.where((l) => l != 'Semua Lokasi').toList();

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  UserProfileData.tr(
                    'Pilih Lokasi di Bandung',
                    'Choose Location in Bandung',
                    'Pilih Lokasi di Bandung',
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                ...options.map((loc) {
                  final isCurrent = UserProfileData.currentUser.location == loc;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.location_on,
                      color: isCurrent ? Colors.orange : Colors.grey,
                    ),
                    title: Text(
                      '$loc, Bandung',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: isCurrent
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.check, color: Colors.orange)
                        : null,
                    onTap: () {
                      UserProfileData.currentUser.location = loc;
                      UserProfileData.notifySettingsChanged();
                      Navigator.pop(ctx);
                      setState(() {});
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final textColor = isDark ? Colors.white : Colors.black87;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          UserProfileData.tr(
                            'Notifikasi Kuliner',
                            'Culinary Notifications',
                            'Notifikasi Kuliner',
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Switch(
                          value: _notificationsEnabled,
                          activeThumbColor: Colors.orange,
                          onChanged: (val) async {
                            if (val &&
                                !await NotificationService.instance
                                    .requestPermission()) {
                              return;
                            }
                            if (!ctx.mounted) return;
                            setSheetState(
                              () =>
                                  UserProfileData
                                          .currentUser
                                          .notificationsEnabled =
                                      val,
                            );
                            await AppStorageService.instance
                                .persistCurrentUser();
                          },
                        ),
                      ],
                    ),
                    const Divider(),
                    if (UserProfileData.currentUser.isLoggedIn &&
                        AppStorageService.instance.cloud != null)
                      Flexible(
                        child: ValueListenableBuilder(
                          valueListenable:
                              AppStorageService.instance.cloud!.inbox,
                          builder: (context, items, _) => ListView(
                            shrinkWrap: true,
                            children: [
                              if (items.isEmpty)
                                const ListTile(
                                  title: Text('Belum ada pembaruan pengajuan.'),
                                ),
                              for (final entry in items)
                                ListTile(
                                  leading: Icon(
                                    entry['status'] == 'approved'
                                        ? Icons.check_circle_outline
                                        : Icons.info_outline,
                                  ),
                                  title: Text(entry['title']),
                                  subtitle: Text(entry['body']),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.of(
                                      this.context,
                                      rootNavigator: true,
                                    ).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const SubmissionHistoryPage(),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (!_notificationsEnabled)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          UserProfileData.tr(
                            'Notifikasi kuliner sedang dinonaktifkan.',
                            'Culinary notifications are currently muted.',
                            'Notifikasi kuliner nuju dipareuman.',
                          ),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    else ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Colors.orange,
                          child: Icon(
                            Icons.local_fire_department,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          UserProfileData.tr(
                            'Kuliner Trending di ${UserProfileData.currentUser.location}',
                            'Trending Culinary in ${UserProfileData.currentUser.location}',
                            'Kuliner Trending di ${UserProfileData.currentUser.location}',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          UserProfileData.tr(
                            'Cek tempat makan paling banyak dikunjungi minggu ini!',
                            'Check out the most visited spots this week!',
                            'Tingali tempat tuang paling sering didatangan minggu ieu!',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Restaurant> get filteredRestaurants {
    final allTrending = ClickTracker.getTrendingRestaurants();
    if (selectedCategory == 'Semua') {
      return allTrending;
    }
    return allTrending
        .where((item) => item.category == selectedCategory)
        .toList();
  }

  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Seblak':
        return Icons.local_fire_department;
      case 'Bakso':
        return Icons.soup_kitchen;
      case 'Mie Ayam':
        return Icons.ramen_dining;
      case 'Cafe':
        return Icons.local_cafe;
      case 'Sunda':
        return Icons.rice_bowl;
      default:
        return Icons.restaurant_menu;
    }
  }

  Color getCategoryPastelColor(String category, bool isDark) {
    if (isDark) {
      return const Color(0xFF1E1E1E);
    }
    switch (category) {
      case 'Seblak':
        return Colors.red.shade50;
      case 'Bakso':
        return Colors.amber.shade50;
      case 'Mie Ayam':
        return Colors.purple.shade50;
      case 'Cafe':
        return Colors.brown.shade50;
      case 'Sunda':
        return Colors.teal.shade50;
      default:
        return Colors.orange.shade50;
    }
  }

  Color getCategoryIconColor(String category) {
    switch (category) {
      case 'Seblak':
        return Colors.red;
      case 'Bakso':
        return Colors.amber.shade800;
      case 'Mie Ayam':
        return Colors.purple;
      case 'Cafe':
        return Colors.brown;
      case 'Sunda':
        return Colors.teal;
      default:
        return Colors.orange;
    }
  }

  String _translateCategory(String category) {
    if (category == 'Semua') {
      return UserProfileData.tr('Semua', 'All', 'Sadaya');
    }
    return category;
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return ValueListenableBuilder<int>(
      valueListenable: ClickTracker.version,
      builder: (context, _, _) {
        final daftarKuliner = filteredRestaurants;
        final recommendedCategories = ClickTracker.getRecommendedCategories();
        final trendingRestaurants = ClickTracker.getTrendingRestaurants();

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 105.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header Lokasi Bandung (Tersinkron dengan Profil)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _showLocationPicker(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                UserProfileData.tr(
                                  'Lokasi Kuliner',
                                  'Culinary Location',
                                  'Lokasi Kuliner',
                                ),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: Colors.orange,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      UserProfileData.currentUser.location ==
                                              'Bandung'
                                          ? 'Bandung'
                                          : '${UserProfileData.currentUser.location}, Bandung',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 18,
                                    color: textColor,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor),
                        ),
                        child: IconButton(
                          icon: Icon(
                            _notificationsEnabled
                                ? Icons.notifications_none
                                : Icons.notifications_off_outlined,
                            size: 20,
                            color: textColor,
                          ),
                          onPressed: () => _showNotificationsSheet(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. Banner Info/Rekomendasi Warna Orange (Sesuai Referensi Desain)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.restaurant_menu,
                            color: Colors.orange,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            UserProfileData.tr(
                              'Temukan rekomendasi kuliner populer di Bandung!',
                              'Discover popular culinary spots in Bandung!',
                              'Panggihan rekomendasi kuliner populér di Bandung!',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            if (trendingRestaurants.isNotEmpty) {
                              final topSpot = trendingRestaurants.first;
                              ClickTracker.recordRestaurantClick(topSpot);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      RestaurantDetailPage(restaurant: topSpot),
                                ),
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade300,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              UserProfileData.tr(
                                'Lihat #1',
                                'View #1',
                                'Tingali #1',
                              ),
                              style: const TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Section Kategori dengan Kotak Pastel (Urut otomatis berdasarkan klik)
                  Text(
                    UserProfileData.tr('Kategori', 'Categories', 'Kategori'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: recommendedCategories.map((category) {
                        final isSelected = selectedCategory == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 14.0),
                          child: GestureDetector(
                            onTap: () {
                              ClickTracker.recordCategoryClick(category);
                              setState(() {
                                selectedCategory = category;
                              });
                            },
                            child: Column(
                              children: [
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.orange
                                        : getCategoryPastelColor(
                                            category,
                                            isDark,
                                          ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: isSelected
                                        ? Border.all(
                                            color: Colors.orange.shade700,
                                            width: 2,
                                          )
                                        : (isDark
                                              ? Border.all(color: borderColor)
                                              : null),
                                  ),
                                  child: Icon(
                                    getCategoryIcon(category),
                                    color: isSelected
                                        ? Colors.white
                                        : getCategoryIconColor(category),
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _translateCategory(category),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.orange
                                        : textColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 4. Section Trending (Top 4 paling sering diklik)
                  _buildSectionHeader(
                    title: UserProfileData.tr(
                      'Trending',
                      'Trending',
                      'Trending',
                    ),
                    textColor: textColor,
                    onTapViewAll: () {
                      MainScaffold.showSearch(
                        context,
                        category: selectedCategory,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 230,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: trendingRestaurants.length > 4
                          ? 4
                          : trendingRestaurants.length,
                      itemBuilder: (context, index) {
                        return Container(
                          width: 165,
                          margin: const EdgeInsets.only(right: 12),
                          child: FoodCard(
                            restaurant: trendingRestaurants[index],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 6. Section Rekomendasi Kuliner (Grid 2 Kolom, urut klik terbanyak dari kiri atas)
                  _buildSectionHeader(
                    title: selectedCategory == 'Semua'
                        ? UserProfileData.tr(
                            'Rekomendasi Kuliner',
                            'Culinary Recommendations',
                            'Rekomendasi Kuliner',
                          )
                        : '${UserProfileData.tr('Rekomendasi', 'Recommended', 'Rekomendasi')} $selectedCategory',
                    textColor: textColor,
                    onTapViewAll: () {
                      MainScaffold.showSearch(
                        context,
                        category: selectedCategory,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: daftarKuliner.length,
                    itemBuilder: (context, index) {
                      return FoodCard(restaurant: daftarKuliner[index]);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required Color textColor,
    required VoidCallback onTapViewAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
        GestureDetector(
          onTap: onTapViewAll,
          child: Row(
            children: [
              Text(
                UserProfileData.tr('Lihat Semua', 'See All', 'Tingali Sadaya'),
                style: const TextStyle(
                  color: Colors.orange,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, color: Colors.orange, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}
