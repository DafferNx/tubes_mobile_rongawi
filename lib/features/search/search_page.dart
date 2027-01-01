import 'package:material_ui/material_ui.dart';

import '../../core/widgets/category_chip.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/favorite_action.dart';
import '../../services/app_storage_service.dart';
import '../../data/click_tracker.dart';
import '../../data/dummy_restaurants.dart';
import '../profile/edit_profile_page.dart';
import '../restaurant/restaurant_detail_page.dart';
import 'filter_bottom_sheet.dart';

class SearchPage extends StatefulWidget {
  final String initialCategory;

  const SearchPage({super.key, this.initialCategory = 'Semua'});

  @override
  State<SearchPage> createState() => SearchPageState();
}

class SearchPageState extends State<SearchPage> {
  final TextEditingController searchController = TextEditingController();
  late String selectedCategory;
  String selectedLocation = 'Semua Lokasi';
  double selectedRating = 0.0;
  RangeValues selectedPriceRange = const RangeValues(10000, 100000);

  final List<String> topSearches = [
    'Seblak Mercon',
    'Cuanki Serayu',
    'Kopi Toko Djawa',
    'Mie Ayam',
    'Nasi Ibu Imas',
  ];

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Restaurant> getFilteredRestaurants() {
    final query = searchController.text.trim().toLowerCase();

    return ClickTracker.restaurants.where((item) {
      final cocokNama = [
        item.name,
        item.category,
        item.address,
        item.location,
      ].any((v) => v.toLowerCase().contains(query));
      final cocokKategori =
          selectedCategory == 'Semua' || item.category == selectedCategory;
      final cocokLokasi =
          selectedLocation == 'Semua Lokasi' ||
          item.location == selectedLocation;
      final cocokRating =
          AppStorageService.instance.getEffectiveRating(
            item.name,
            item.rating,
          ) >=
          selectedRating;
      final prices =
          RegExp(r'[0-9]+(?:[.,][0-9]{3})*')
              .allMatches(item.priceRange)
              .map((m) => double.parse(m[0]!.replaceAll(RegExp(r'[.,]'), '')))
              .map((v) => v < 1000 ? v * 1000 : v)
              .toList()
            ..sort();
      final cocokHarga =
          prices.isEmpty ||
          (selectedPriceRange.start == 10000 &&
              selectedPriceRange.end == 100000) ||
          (prices.first <= selectedPriceRange.end &&
              prices.last >= selectedPriceRange.start);
      return cocokNama &&
          cocokKategori &&
          cocokLokasi &&
          cocokRating &&
          cocokHarga;
    }).toList();
  }

  void bukaFilter() async {
    final isDark = UserProfileData.isDarkMode;
    final hasilFilter = await showModalBottomSheet<Map<String, dynamic>>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => FilterBottomSheet(
        initialCategory: selectedCategory,
        initialLocation: selectedLocation,
        initialRating: selectedRating,
        initialPriceRange: selectedPriceRange,
      ),
    );

    if (!mounted) return;
    if (hasilFilter != null) {
      setState(() {
        selectedCategory = hasilFilter['category'] ?? 'Semua';
        selectedLocation = hasilFilter['location'] ?? 'Semua Lokasi';
        selectedRating = hasilFilter['rating'] ?? 0.0;
        selectedPriceRange =
            hasilFilter['priceRange'] ?? const RangeValues(10000, 100000);
      });
    }
  }

  void applyCategory(String category) {
    setState(() {
      searchController.clear();
      selectedCategory = category;
      selectedLocation = 'Semua Lokasi';
      selectedRating = 0;
      selectedPriceRange = const RangeValues(10000, 100000);
    });
  }

  void resetPencarian() {
    setState(() {
      searchController.clear();
      selectedCategory = 'Semua';
      selectedLocation = 'Semua Lokasi';
      selectedRating = 0.0;
      selectedPriceRange = const RangeValues(10000, 100000);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bisaKembali = Navigator.canPop(context);
    final isDark = UserProfileData.isDarkMode;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final chipBg = isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ClickTracker.version,
        AppStorageService.instance.ratingsNotifier,
      ]),
      builder: (context, _) {
        final hasilPencarian = getFilteredRestaurants();
        final recommendedCategories = ClickTracker.getRecommendedCategories();

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 105.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Baris Search Bar Atas (Sesuai Referensi Desain Layar Kanan)
                  Row(
                    children: [
                      if (bisaKembali) ...[
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: chipBg,
                            child: Icon(Icons.chevron_left, color: textColor),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(24),
                            border: isDark
                                ? Border.all(color: borderColor)
                                : null,
                          ),
                          child: TextField(
                            controller: searchController,
                            style: TextStyle(color: textColor, fontSize: 13),
                            onChanged: (value) {
                              setState(() {});
                            },
                            decoration: InputDecoration(
                              hintText: UserProfileData.tr(
                                'Cari kuliner Bandung...',
                                'Search Bandung culinary...',
                                'Milari kuliner Bandung...',
                              ),
                              hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: isDark ? Colors.grey : Colors.black54,
                                size: 20,
                              ),
                              suffixIcon: searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          searchController.clear();
                                        });
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: bukaFilter,
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: isDark
                              ? Colors.orange.withValues(alpha: 0.15)
                              : Colors.orange.shade50,
                          child: const Icon(
                            Icons.tune,
                            color: Colors.orange,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // 2. Section Kategori (Wrap Chip Bergambar - Sesuai "Category" di Referensi)
                  Text(
                    UserProfileData.tr('Kategori', 'Categories', 'Kategori'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: recommendedCategories.map((kategori) {
                      return CategoryChip(
                        label: kategori,
                        isSelected: selectedCategory == kategori,
                        onTap: () {
                          ClickTracker.recordCategoryClick(kategori);
                          setState(() {
                            selectedCategory = kategori;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  // 3. Section Pencarian Populer (Sesuai "Top Searches" di Referensi)
                  Text(
                    UserProfileData.tr(
                      'Pencarian Populer',
                      'Top Searches',
                      'Pilarian Populér',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: topSearches.map((kata) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            searchController.text = kata;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(20),
                            border: isDark
                                ? Border.all(color: borderColor)
                                : null,
                          ),
                          child: Text(
                            kata,
                            style: TextStyle(
                              fontSize: 12,
                              color: textColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // 4. Header Hasil Pencarian (Tombol Reset tampil hanya jika ada pencarian/filter aktif)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${UserProfileData.tr('Hasil Pencarian', 'Search Results', 'Hasil Pilarian')} (${hasilPencarian.length})',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: textColor,
                          ),
                        ),
                      ),
                      if (searchController.text.isNotEmpty ||
                          selectedCategory != 'Semua' ||
                          selectedLocation != 'Semua Lokasi' ||
                          selectedRating > 0.0 ||
                          selectedPriceRange.start > 10000 ||
                          selectedPriceRange.end < 100000) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: resetPencarian,
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 5. Grid Hasil Pencarian atau Empty State (Sesuai Referensi)
                  if (hasilPencarian.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40.0),
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.orange.withValues(alpha: 0.15)
                                    : Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.search_off,
                                size: 40,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              UserProfileData.tr(
                                'Kuliner tidak ditemukan',
                                'No culinary spots found',
                                'Kuliner teu kapanggih',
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
                                'Coba gunakan kata kunci atau filter lain.',
                                'Try using different keywords or filters.',
                                'Cobi nganggo kecap konci atanapi saringan sanés.',
                              ),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: hasilPencarian.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        return _buildSearchResultCard(
                          item: hasilPencarian[index],
                          isDark: isDark,
                          textColor: textColor,
                          borderColor: borderColor,
                        );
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

  Widget _buildSearchResultCard({
    required Restaurant item,
    required bool isDark,
    required Color textColor,
    required Color borderColor,
  }) {
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    return GestureDetector(
      onTap: () {
        ClickTracker.recordRestaurantClick(item);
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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppImage(
                path: item.imageUrl,
                width: 88,
                height: 88,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${AppStorageService.instance.getEffectiveRating(item.name, item.rating)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.category,
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.priceRange,
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 13,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${item.location} • ${item.distance}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ValueListenableBuilder(
              valueListenable: AppStorageService.instance.favoritesNotifier,
              builder: (context, _, _) {
                final saved = AppStorageService.instance.isFavorite(item.name);
                return IconButton(
                  tooltip: saved ? 'Hapus dari favorit' : 'Simpan ke favorit',
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    color: Colors.orange,
                  ),
                  onPressed: () => changeFavorite(context, item.name),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
