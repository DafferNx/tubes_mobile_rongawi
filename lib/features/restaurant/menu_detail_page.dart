import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/fullscreen_image_viewer.dart';
import '../../core/widgets/star_rating_widget.dart';
import '../../services/app_storage_service.dart';
import '../profile/edit_profile_page.dart';

class MenuDetailPage extends StatelessWidget {
  final String name;
  final String price;
  final String image;
  final String description;
  final String? calories;
  final String? prepTime;
  final String? category;
  final String? spicyLevel;
  final bool isFavorite;
  final String restaurantName;

  const MenuDetailPage({
    super.key,
    required this.name,
    required this.price,
    required this.image,
    required this.description,
    this.calories,
    this.prepTime,
    this.category,
    this.spicyLevel,
    this.isFavorite = false,
    this.restaurantName = '',
  });

  String get _ratingKey => 'menu:$restaurantName:$name';

  void _openFullscreenImage(BuildContext context) {
    FullscreenImageViewer.open(
      context,
      images: [image],
      initialIndex: 0,
      title: name,
      heroTagPrefix: 'menu_image_$name',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark ||
        UserProfileData.isDarkMode;
    final sheetBg = isDark ? const Color(0xFF121212) : Colors.white;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF7F7F9);
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;

    return Scaffold(
      backgroundColor: sheetBg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header gambar menu dengan pinch-to-zoom & fullscreen viewer
            SizedBox(
              height: 320,
              width: double.infinity,
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: () => _openFullscreenImage(context),
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 3.5,
                      child: Hero(
                        tag: 'menu_image_${name}_0',
                        child: AppImage(
                          path: image,
                          width: double.infinity,
                          height: 320,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.fastfood,
                          fallbackIconSize: 52,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      height: 320,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.42),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.58),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 16,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: CircleAvatar(
                          backgroundColor: Colors.black.withValues(alpha: 0.52),
                          child: IconButton(
                            tooltip: UserProfileData.tr('Kembali', 'Back'),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 16,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: CircleAvatar(
                          backgroundColor: Colors.black.withValues(alpha: 0.52),
                          child: IconButton(
                            tooltip: UserProfileData.tr(
                              'Lihat Fullscreen & Zoom',
                              'View Fullscreen & Zoom',
                            ),
                            icon: const Icon(
                              Icons.fullscreen_rounded,
                              color: Colors.white,
                            ),
                            onPressed: () => _openFullscreenImage(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 32,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _openFullscreenImage(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.zoom_in_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                UserProfileData.tr(
                                  'Ketuk untuk zoom',
                                  'Tap to zoom',
                                ),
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
                ],
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade700
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      price,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Badge informasi dinamis sesuai data menu
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (category != null)
                          _buildInfoBadge(
                            Icons.category_outlined,
                            category!,
                            Colors.purple,
                          ),
                        if (calories != null)
                          _buildInfoBadge(
                            Icons.local_fire_department,
                            calories!,
                            Colors.orange,
                          ),
                        if (prepTime != null)
                          _buildInfoBadge(
                            Icons.access_time,
                            prepTime!,
                            Colors.blue,
                          ),
                        if (spicyLevel != null)
                          _buildInfoBadge(
                            Icons.bolt,
                            spicyLevel!,
                            Colors.deepOrange,
                          ),
                        if (isFavorite)
                          _buildInfoBadge(
                            Icons.favorite,
                            UserProfileData.tr('Favorit', 'Favorite'),
                            Colors.red,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Rating Menu Interaktif (Bagian Orang 2)
                    ValueListenableBuilder<List<RatingRecord>>(
                      valueListenable:
                          AppStorageService.instance.ratingsNotifier,
                      builder: (context, _, _) {
                        final storage = AppStorageService.instance;
                        const baseMenuRating = 0.0;
                        final effectiveRating = storage.getEffectiveRating(
                          _ratingKey,
                          baseMenuRating,
                          baseWeight: 0,
                        );
                        final ratingCount = storage.getRatingCount(
                          _ratingKey,
                          baseCount: 0,
                        );
                        final userRecord = storage.getUserRatingRecord(
                          _ratingKey,
                        );

                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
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
                                    UserProfileData.tr(
                                      'Rating Menu',
                                      'Menu Rating',
                                    ),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: Colors.amber,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        ratingCount == 0
                                            ? '–'
                                            : effectiveRating.toStringAsFixed(
                                                1,
                                              ),
                                        style: TextStyle(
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
                                ],
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: InteractiveStarBar(
                                  rating: userRecord?.rating.round() ?? 0,
                                  starSize: 32,
                                  onChanged: (stars) {
                                    showRatingBottomSheet(
                                      context,
                                      targetKey: _ratingKey,
                                      title: name,
                                      baseRating: baseMenuRating,
                                      isRestaurant: false,
                                      initialStars: stars,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 4),
                              Center(
                                child: Text(
                                  userRecord != null
                                      ? UserProfileData.tr(
                                          'Rating kamu: ${userRecord.rating.round()} ★',
                                          'Your rating: ${userRecord.rating.round()} ★',
                                        )
                                      : UserProfileData.tr(
                                          'Ketuk bintang untuk menilai menu ini',
                                          'Tap stars to rate this menu',
                                        ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: userRecord != null
                                        ? Colors.orange
                                        : subTextColor,
                                    fontWeight: userRecord != null
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),
                    Text(
                      UserProfileData.tr('Deskripsi Menu', 'Menu Description'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: subTextColor,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      UserProfileData.tr(
                        'Catatan / Review Singkat',
                        'Notes / Short Review',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.format_quote,
                            color: isDark
                                ? Colors.grey.shade500
                                : Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ValueListenableBuilder<List<RatingRecord>>(
                              valueListenable:
                                  AppStorageService.instance.ratingsNotifier,
                              builder: (_, _, _) {
                                final notes = AppStorageService.instance
                                    .getRatingsFor(_ratingKey)
                                    .where((r) => r.note.trim().isNotEmpty);
                                return Text(
                                  notes.isEmpty
                                      ? 'Belum ada catatan.'
                                      : notes
                                            .take(3)
                                            .map(
                                              (r) =>
                                                  '${r.userName} • ${r.note}',
                                            )
                                            .join('\n'),
                                  style: TextStyle(color: textColor),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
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
