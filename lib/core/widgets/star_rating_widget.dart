import 'package:flutter/material.dart';

import '../../data/firestore_service.dart';
import '../../features/profile/edit_profile_page.dart';
import '../../services/app_storage_service.dart';
import 'top_toast.dart';

/// Baris ikon bintang interaktif (1–5 bintang) untuk memberikan rating.
class InteractiveStarBar extends StatelessWidget {
  final int rating;
  final ValueChanged<int> onChanged;
  final double starSize;
  final MainAxisAlignment alignment;

  const InteractiveStarBar({
    super.key,
    required this.rating,
    required this.onChanged,
    this.starSize = 36,
    this.alignment = MainAxisAlignment.center,
  });

  static String labelFor(int stars) {
    switch (stars) {
      case 1:
        return UserProfileData.tr('Kurang memuaskan', 'Poor');
      case 2:
        return UserProfileData.tr('Cukup', 'Fair');
      case 3:
        return UserProfileData.tr('Bagus', 'Good');
      case 4:
        return UserProfileData.tr('Sangat bagus', 'Very good');
      case 5:
        return UserProfileData.tr('Luar biasa!', 'Excellent!');
      default:
        return UserProfileData.tr(
          'Ketuk bintang untuk memberi rating',
          'Tap a star to rate',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        final isSelected = starValue <= rating;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(starValue),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: AnimatedScale(
              scale: isSelected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: Icon(
                isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isSelected ? Colors.amber : Colors.grey.shade400,
                size: starSize,
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Menampilkan bottom sheet untuk memberikan atau memperbarui rating bintang
/// pada restoran maupun menu (Bagian Orang 2).
Future<double?> showRatingBottomSheet(
  BuildContext context, {
  required String targetKey,
  required String title,
  required double baseRating,
  bool isRestaurant = true,
  int? initialStars,
}) async {
  final storage = AppStorageService.instance;
  final existing = storage.getUserRatingRecord(targetKey);
  int selectedStars =
      initialStars ?? existing?.rating.round().clamp(1, 5) ?? 0;
  final noteController = TextEditingController(text: existing?.note ?? '');

  final result = await showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final isDark =
          Theme.of(sheetContext).brightness == Brightness.dark ||
          UserProfileData.isDarkMode;
      final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
      final textColor = isDark ? Colors.white : Colors.black87;
      final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
      final fieldFill = isDark
          ? const Color(0xFF2A2A2A)
          : const Color(0xFFF5F6F8);

      return StatefulBuilder(
        builder: (context, setModalState) {
          final bottomInset = MediaQuery.of(context).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey.shade700
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    existing != null
                        ? UserProfileData.tr(
                            'Ubah Rating Kamu',
                            'Update Your Rating',
                          )
                        : UserProfileData.tr('Beri Rating', 'Rate This Place'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: subTextColor),
                  ),
                  const SizedBox(height: 18),
                  InteractiveStarBar(
                    rating: selectedStars,
                    starSize: 42,
                    onChanged: (val) {
                      setModalState(() => selectedStars = val);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    InteractiveStarBar.labelFor(selectedStars),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: selectedStars > 0 ? Colors.orange : subTextColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    style: TextStyle(color: textColor, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: UserProfileData.tr(
                        'Tulis catatan singkat (opsional)...',
                        'Write a short note (optional)...',
                      ),
                      hintStyle: TextStyle(color: subTextColor, fontSize: 13.5),
                      filled: true,
                      fillColor: fieldFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: selectedStars == 0
                          ? null
                          : () async {
                              final newAvg = await storage.submitRating(
                                targetKey: targetKey,
                                rating: selectedStars.toDouble(),
                                note: noteController.text,
                                baseRating: baseRating,
                              );
                              if (isRestaurant) {
                                final uid = UserProfileData.currentUser.isLoggedIn
                                    ? UserProfileData.currentUser.email
                                    : 'guest';
                                // Sinkronisasi opsional ke Firestore
                                FirestoreService.saveRestaurantRating(
                                  restaurantName: targetKey,
                                  userId: uid,
                                  rating: selectedStars.toDouble(),
                                  newAverageRating: newAvg,
                                  note: noteController.text.trim(),
                                );
                              }
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop(newAvg);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: isDark
                            ? Colors.grey.shade800
                            : Colors.grey.shade300,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.star_rounded, size: 20),
                      label: Text(
                        selectedStars == 0
                            ? UserProfileData.tr(
                                'Pilih Bintang Dulu',
                                'Select a Star First',
                              )
                            : UserProfileData.tr(
                                'Kirim Rating ($selectedStars ★)',
                                'Submit Rating ($selectedStars ★)',
                              ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  noteController.dispose();

  if (result != null && context.mounted) {
    showTopToast(
      context,
      UserProfileData.tr(
        'Rating $selectedStars ★ untuk $title berhasil disimpan!',
        'Rating $selectedStars ★ for $title saved!',
      ),
      icon: Icons.star_rounded,
      backgroundColor: Colors.orange.shade700,
    );
  }
  return result;
}
