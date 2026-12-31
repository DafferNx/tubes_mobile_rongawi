import 'package:flutter/material.dart';

import '../../navigation/main_scaffold.dart';

import '../../core/widgets/food_card.dart';
import '../../data/click_tracker.dart';
import '../../data/dummy_restaurants.dart';
import '../profile/edit_profile_page.dart';
import '../restaurant/restaurant_detail_page.dart';
import '../search/filter_page.dart';
import '../search/search_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedCategory = 'Semua';

  List<Restaurant> get filteredRestaurants {
    final allRestaurants = ClickTracker.restaurants;
    if (selectedCategory == 'Semua') {
      return allRestaurants;
    }
    return allRestaurants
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
    final searchBg = isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return ValueListenableBuilder<int>(
      valueListenable: ClickTracker.version,
      builder: (context, _, _) {
        final daftarKuliner = filteredRestaurants;
        final recommendedCategories = ClickTracker.getRecommendedCategories();
        final trendingRestaurants = ClickTracker.getTrendingRestaurants();
        final trendingEntries = ClickTracker.getTrendingTable();

        return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 105.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Lokasi Bandung (Sesuai Referensi Desain)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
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
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.orange,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                UserProfileData.tr(
                                  'Bandung, Jawa Barat',
                                  'Bandung, West Java',
                                  'Bandung, Jawa Kulon',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: textColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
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
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.notifications_none,
                        size: 20,
                        color: textColor,
                      ),
                      onPressed: () {},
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
                        MainScaffold.showSearch(context);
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
                          UserProfileData.tr('Eksplor', 'Explore', 'Éksplor'),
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
              const SizedBox(height: 16),

              // 3. Search Bar dengan Tombol Filter di Kanan (Sesuai Referensi Desain)
              GestureDetector(
                onTap: () {
                  MainScaffold.showSearch(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: searchBg,
                    borderRadius: BorderRadius.circular(12),
                    border: isDark ? Border.all(color: borderColor) : null,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.grey, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          UserProfileData.tr(
                            'Cari seblak, bakso, mie ayam, cafe...',
                            'Search seblak, bakso, chicken noodles, cafe...',
                            'Milari seblak, baso, mie ayam, cafe...',
                          ),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          MainScaffold.showSearch(context, openFilter: true);
                        },
                        child: Icon(Icons.tune, color: textColor, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 4. Section Kategori dengan Kotak Pastel (Sesuai Referensi Desain)
              _buildSectionHeader(
                title: UserProfileData.tr('Kategori', 'Categories', 'Kategori'),
                textColor: textColor,
                onTapViewAll: () {
                  MainScaffold.showSearch(context);
                },
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: recommendedCategories.map((category) {
                    final isSelected = selectedCategory == category;
                    final clickCount = ClickTracker.getCategoryClickCount(
                      category,
                    );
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
                            Stack(
                              clipBehavior: Clip.none,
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
                                if (category != 'Semua' && clickCount > 0)
                                  Positioned(
                                    top: -4,
                                    right: -4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade700,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${clickCount}x',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _translateCategory(category),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected ? Colors.orange : textColor,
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

              // 5. Section Tempat Populer (Horizontal ListView - Sesuai "Best Selling Items")
              _buildSectionHeader(
                title: UserProfileData.tr(
                  'Tempat Populer',
                  'Popular Spots',
                  'Tempat Populér',
                ),
                textColor: textColor,
                onTapViewAll: () {
                  MainScaffold.showSearch(context, category: selectedCategory);
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 230,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: trendingRestaurants.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 165,
                      margin: const EdgeInsets.only(right: 12),
                      child: FoodCard(restaurant: trendingRestaurants[index]),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // 5b. Tabel Trending (Statistik Popularitas Berdasarkan Jumlah Klik)
              Text(
                UserProfileData.tr(
                  'Tabel Trending Kuliner',
                  'Culinary Trending Table',
                  'Tabél Trending Kuliner',
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              _buildTrendingTable(
                entries: trendingEntries,
                isDark: isDark,
                textColor: textColor,
                borderColor: borderColor,
              ),
              const SizedBox(height: 24),

              // 6. Section Rekomendasi Kuliner (Grid 2 Kolom)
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
                  MainScaffold.showSearch(context, category: selectedCategory);
                },
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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

  Widget _buildTrendingTable({
    required List<TrendingEntry> entries,
    required bool isDark,
    required Color textColor,
    required Color borderColor,
  }) {
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final headerBg = isDark
        ? Colors.orange.withValues(alpha: 0.18)
        : Colors.orange.shade50;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const SizedBox(
                  width: 28,
                  child: Text(
                    '#',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.orange,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    UserProfileData.tr('Restoran', 'Restaurant', 'Résto'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: textColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    UserProfileData.tr('Kategori', 'Category', 'Kategori'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: textColor,
                    ),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    UserProfileData.tr('Klik', 'Clicks', 'Klik'),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...entries.asMap().entries.map((mapEntry) {
            final rank = mapEntry.key + 1;
            final entry = mapEntry.value;
            return InkWell(
              onTap: () {
                final restaurant = ClickTracker.findRestaurantByName(
                  entry.restaurantName,
                );
                if (restaurant != null) {
                  ClickTracker.recordRestaurantClick(restaurant);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          RestaurantDetailPage(restaurant: restaurant),
                    ),
                  );
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: borderColor, width: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '$rank',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: rank <= 3 ? Colors.orange : Colors.grey,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: Text(
                        entry.restaurantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        entry.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${entry.clickCount}x',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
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
