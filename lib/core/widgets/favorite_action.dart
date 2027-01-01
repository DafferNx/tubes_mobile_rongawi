import 'package:material_ui/material_ui.dart';

import '../../services/app_storage_service.dart';
import '../../features/profile/edit_profile_page.dart';
import 'top_toast.dart';

Future<void> changeFavorite(
  BuildContext context,
  String name, {
  bool feedback = false,
}) async {
  final storage = AppStorageService.instance;
  final adding = !storage.isFavorite(name);
  final guest = !UserProfileData.currentUser.isLoggedIn;
  try {
    await storage.toggleFavorite(name);
  } catch (_) {
    if (context.mounted) {
      showTopToast(
        context,
        'Favorit gagal diperbarui. Coba lagi.',
        icon: Icons.error_outline,
        backgroundColor: Colors.red,
      );
    }
    return;
  }
  if (!context.mounted || !feedback) return;
  showTopToast(
    context,
    adding
        ? UserProfileData.tr(
            guest
                ? '$name disimpan di perangkat ini'
                : '$name ditambahkan ke favorit',
            guest ? '$name saved on this device' : '$name added to favorites',
          )
        : UserProfileData.tr(
            '$name dihapus dari favorit',
            '$name removed from favorites',
          ),
    icon: adding ? Icons.favorite : Icons.favorite_border,
    backgroundColor: adding ? Colors.orange.shade700 : Colors.grey.shade700,
  );
}
