import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/top_toast.dart';
import '../../data/dummy_restaurants.dart';
import '../../services/app_storage_service.dart';
import '../profile/edit_profile_page.dart';
import 'submission_history_page.dart';

void showSuccess(BuildContext context, String action) {
  final isDark = UserProfileData.isDarkMode;
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        UserProfileData.tr('Berhasil', 'Success', 'Hasil'),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.black87,
        ),
      ),
      content: Text(
        action,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text(
            'OK',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

// ============================= FRIENDS PAGE (TASK C) =============================

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final TextEditingController _searchController = TextEditingController();

  bool get _isDark => UserProfileData.isDarkMode;
  String _tr(String id, String en, [String? su]) =>
      UserProfileData.tr(id, en, su);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFriendDetailSheet(FriendProfile friend) {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final subBox = _isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100;

    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ClipOval(
                    child: AppImage(
                      path: friend.avatarAsset,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.person,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          friend.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Text(
                          friend.username,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: subBox,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  friend.bio,
                  style: TextStyle(fontSize: 13, color: textColor, height: 1.4),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _infoChip(
                      icon: Icons.restaurant_menu,
                      label: friend.favoriteCategory,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _infoChip(
                      icon: Icons.place_outlined,
                      label: friend.favoriteSpot,
                    ),
                  ),
                ],
              ),
              if (friend.status == 'friend') ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _confirmRemoveFriend(friend);
                    },
                    icon: const Icon(Icons.person_remove_outlined, size: 18),
                    label: Text(
                      _tr('Hapus Teman', 'Remove Friend', 'Hapus Réncang'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _isDark
            ? Colors.orange.withValues(alpha: 0.16)
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.orange),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.orange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRemoveFriend(FriendProfile friend) {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _tr('Hapus Teman', 'Remove Friend', 'Hapus Réncang'),
          style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
        ),
        content: Text(
          _tr(
            'Hapus ${friend.name} dari daftar teman kulinermu?',
            'Remove ${friend.name} from your culinary friends list?',
            'Hapus ${friend.name} ti daptar réncang kuliner?',
          ),
          style: TextStyle(color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _tr('Batal', 'Cancel', 'Batal'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await AppStorageService.instance.removeFriend(friend.id);
              if (!mounted) return;
              showTopToast(
                context,
                _tr(
                  '${friend.name} dihapus dari daftar teman.',
                  '${friend.name} removed from friends.',
                  '${friend.name} dihapus ti daptar réncang.',
                ),
                backgroundColor: Colors.grey.shade800,
                icon: Icons.person_remove_outlined,
              );
            },
            child: Text(
              _tr('Hapus', 'Remove', 'Hapus'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFB);
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        title: Text(
          _tr('Teman Kuliner', 'Culinary Friends', 'Réncang Kuliner'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<FriendProfile>>(
        valueListenable: AppStorageService.instance.friendsNotifier,
        builder: (builderContext, allFriends, _) {
          final query = _searchController.text.trim().toLowerCase();
          final matches = allFriends.where((f) {
            if (query.isEmpty) return true;
            return f.name.toLowerCase().contains(query) ||
                f.username.toLowerCase().contains(query) ||
                f.favoriteSpot.toLowerCase().contains(query);
          }).toList();

          final incoming = matches
              .where((f) => f.status == 'pending_received')
              .toList();
          final friends = matches.where((f) => f.status == 'friend').toList();
          final suggested = matches
              .where(
                (f) => f.status == 'suggested' || f.status == 'pending_sent',
              )
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
            children: [
              TextField(
                controller: _searchController,
                style: TextStyle(color: textColor),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: _tr(
                    'Cari nama, username, atau spot favorit...',
                    'Search name, username, or favorite spot...',
                    'Milari nami, username, atanapi tempat karesep...',
                  ),
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: Colors.orange),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Colors.orange,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (incoming.isNotEmpty) ...[
                Text(
                  '${_tr('Permintaan Masuk', 'Friend Requests', 'Pamundut Réncang')} • ${incoming.length}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                for (final req in incoming)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        ClipOval(
                          child: AppImage(
                            path: req.avatarAsset,
                            width: 46,
                            height: 46,
                            fallbackIcon: Icons.person,
                            fallbackIconSize: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '${req.username} • ${req.favoriteCategory}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: _tr('Tolak', 'Decline', 'Tolak'),
                          onPressed: () => AppStorageService.instance
                              .declineFriendRequest(req.id),
                          icon: const Icon(Icons.close, color: Colors.grey),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => AppStorageService.instance
                              .acceptFriendRequest(req.id),
                          child: Text(
                            _tr('Terima', 'Accept', 'Tampi'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
              ],

              Text(
                '${_tr('Daftar Teman', 'Friends List', 'Daptar Réncang')} • ${friends.length}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              if (friends.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    _tr(
                      'Tidak ada teman yang cocok dengan pencarian.',
                      'No friends match your search.',
                      'Teu aya réncang anu cocok.',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                )
              else
                for (final friend in friends)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        onTap: () => _showFriendDetailSheet(friend),
                        leading: ClipOval(
                          child: AppImage(
                            path: friend.avatarAsset,
                            width: 44,
                            height: 44,
                            fallbackIcon: Icons.person,
                            fallbackIconSize: 22,
                          ),
                        ),
                        title: Text(
                          friend.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          '${friend.favoriteCategory} • ${friend.favoriteSpot}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: _tr('Hapus Teman', 'Remove Friend', 'Hapus'),
                          icon: const Icon(
                            Icons.person_remove_outlined,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          onPressed: () => _confirmRemoveFriend(friend),
                        ),
                      ),
                    ),
                  ),

              const SizedBox(height: 18),
              Text(
                _tr(
                  'Rekomendasi Teman',
                  'Suggested Friends',
                  'Rékoméndasi Réncang',
                ),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              if (suggested.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    _tr(
                      'Tidak ada rekomendasi teman lainnya.',
                      'No more suggested friends.',
                      'Teu aya rékoméndasi réncang sanésna.',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                )
              else
                for (final item in suggested)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        onTap: () => _showFriendDetailSheet(item),
                        leading: ClipOval(
                          child: AppImage(
                            path: item.avatarAsset,
                            width: 44,
                            height: 44,
                            fallbackIcon: Icons.person,
                            fallbackIconSize: 22,
                          ),
                        ),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          '${item.username} • ${item.favoriteCategory}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: item.status == 'pending_sent'
                            ? OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.grey),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => AppStorageService.instance
                                    .cancelFriendRequest(item.id),
                                child: Text(
                                  _tr('Menunggu', 'Pending', 'Ngantosan'),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey,
                                  ),
                                ),
                              )
                            : ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () async {
                                  await AppStorageService.instance
                                      .sendFriendRequest(item.id);
                                  if (!mounted) return;
                                  showTopToast(
                                    this.context,
                                    _tr(
                                      'Permintaan pertemanan dikirim ke ${item.name}',
                                      'Friend request sent to ${item.name}',
                                      'Pamundut réncang dikirim ka ${item.name}',
                                    ),
                                    backgroundColor: Colors.green.shade600,
                                    icon: Icons.person_add_alt,
                                  );
                                },
                                icon: const Icon(
                                  Icons.person_add_alt,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                label: Text(
                                  _tr('Tambah', 'Add', 'Tambah'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// ============================= PLACE FORM PAGE (TASK A2 + B8) =============================

class PlaceFormPage extends StatefulWidget {
  final bool admin;
  const PlaceFormPage({super.key, this.admin = false});

  @override
  State<PlaceFormPage> createState() => _PlaceFormPageState();
}

class _PlaceFormPageState extends State<PlaceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceController = TextEditingController();
  final _hoursController = TextEditingController(text: '10.00 - 22.00 WIB');
  final _mapsController = TextEditingController();
  final _descController = TextEditingController();

  late String _selectedCategory;
  late String _selectedLocation;
  String _imagePath = '';
  String? _imageName;

  bool get _isDark => UserProfileData.isDarkMode;
  String _tr(String id, String en, [String? su]) =>
      UserProfileData.tr(id, en, su);

  List<String> get _categories =>
      kategoriKuliner.where((k) => k != 'Semua').toList();
  List<String> get _locations =>
      lokasiBandung.where((l) => l != 'Semua Lokasi').toList();

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.first;
    _selectedLocation = _locations.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _hoursController.dispose();
    _mapsController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _openPhotoPicker() {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Colors.orange,
                ),
                title: Text(
                  _tr('Pilih dari Galeri', 'Choose from Gallery', 'Ti Galéri'),
                  style: TextStyle(color: textColor),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(fromCamera: false);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.orange,
                ),
                title: Text(
                  _tr('Ambil dari Kamera', 'Take Photo', 'Anggo Kaméra'),
                  style: TextStyle(color: textColor),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(fromCamera: true);
                },
              ),
              if (_imagePath.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(
                    _tr('Hapus Foto', 'Remove Photo', 'Hapus Poto'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() {
                      _imagePath = '';
                      _imageName = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto({required bool fromCamera}) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _imagePath = picked.path;
        _imageName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      showTopToast(
        context,
        _tr(
          'Tidak dapat membuka kamera atau galeri pada perangkat ini.',
          'Unable to access camera or gallery on this device.',
          'Teu tiasa muka kaméra atanapi galéri dina alat ieu.',
        ),
        backgroundColor: Colors.red.shade600,
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = UserProfileData.currentUser;
    final submission = PlaceSubmission(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      category: _selectedCategory,
      location: _selectedLocation,
      priceRange: _priceController.text.trim(),
      openHours: _hoursController.text.trim(),
      mapsUrl: _mapsController.text.trim(),
      description: _descController.text.trim(),
      imagePath: _imagePath,
      submittedByName: user.isLoggedIn ? user.fullName : 'Guest',
      submittedByEmail: user.email,
      status: widget.admin ? 'approved' : 'pending',
      createdAtIso: DateTime.now().toIso8601String(),
    );

    if (widget.admin) {
      await AppStorageService.instance.publishDirectlyAsAdmin(submission);
    } else {
      await AppStorageService.instance.submitPlace(submission);
    }

    if (!mounted) return;
    _formKey.currentState!.reset();
    _nameController.clear();
    _addressController.clear();
    _priceController.clear();
    _hoursController.text = '10.00 - 22.00 WIB';
    _mapsController.clear();
    _descController.clear();
    setState(() {
      _imagePath = '';
      _imageName = null;
    });

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _tr('Berhasil', 'Success', 'Hasil'),
          style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
        ),
        content: Text(
          widget.admin
              ? _tr(
                  '${submission.name} berhasil ditambahkan dan langsung tayang di katalog.',
                  '${submission.name} has been published to the catalog.',
                  '${submission.name} hasil ditambihkeun ka katalog.',
                )
              : _tr(
                  'Pengajuan ${submission.name} berhasil dikirim! Silakan tunggu verifikasi admin.',
                  'Submission for ${submission.name} sent! Please await admin review.',
                  'Pangajuan ${submission.name} hasil dikirim! Mangga antos vérifikasi admin.',
                ),
          style: TextStyle(color: textColor),
        ),
        actions: [
          if (!widget.admin)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const SubmissionHistoryPage(),
                  ),
                );
              },
              child: Text(
                _tr('Lihat Riwayat', 'View History', 'Tingali Riwayat'),
                style: const TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String label, String hint, IconData icon) {
    final fillColor = _isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 12.5),
      prefixIcon: Icon(icon, color: Colors.orange, size: 20),
      filled: true,
      fillColor: fillColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.orange, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isDark ? const Color(0xFF121212) : Colors.white;
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        title: Text(
          widget.admin
              ? _tr(
                  'Tambah Tempat Makan',
                  'Add Dining Spot',
                  'Tambih Tempat Tuang',
                )
              : _tr(
                  'Ajukan Tempat Makan',
                  'Submit Dining Spot',
                  'Ajukeun Tempat Tuang',
                ),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
        actions: [
          if (!widget.admin)
            IconButton(
              tooltip: _tr(
                'Riwayat Pengajuan',
                'Submission History',
                'Riwayat Pangajuan',
              ),
              icon: const Icon(Icons.history_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SubmissionHistoryPage(),
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          children: [
            // Banner tombol menuju halaman Riwayat Pengajuan terpisah (Asdos 07:13–07:35)
            if (!widget.admin) ...[
              ValueListenableBuilder<List<PlaceSubmission>>(
                valueListenable: AppStorageService.instance.submissionsNotifier,
                builder: (context, submissions, _) => InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SubmissionHistoryPage(),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _isDark
                          ? Colors.orange.withValues(alpha: 0.14)
                          : Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Colors.orange,
                          radius: 18,
                          child: Icon(
                            Icons.history_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_tr('Riwayat Pengajuan Saya', 'My Submission History', 'Riwayat Pangajuan')} (${submissions.length})',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                _tr(
                                  'Lihat riwayat lengkap status verifikasi admin',
                                  'View full verification status history',
                                  'Tingali riwayat lengkep status vérifikasi',
                                ),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.orange),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],

            Text(
              widget.admin
                  ? _tr(
                      'Lengkapi informasi tempat makan untuk katalog kuliner Bandung Foodies.',
                      'Complete place details for the Bandung Foodies catalog.',
                      'Lengkepan inpormasi tempat tuang pikeun katalog.',
                    )
                  : _tr(
                      'Punya tempat makan favorit di Bandung? Ajukan di sini agar ditinjau admin.',
                      'Know a great dining spot in Bandung? Submit it for admin review.',
                      'Gaduh tempat tuang karesep? Ajukeun di dieu.',
                    ),
              style: const TextStyle(color: Colors.grey, fontSize: 12.5),
            ),
            const SizedBox(height: 16),

            // Upload Foto Asli via image_picker
            GestureDetector(
              onTap: _openPhotoPicker,
              child: Container(
                height: 165,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    style: BorderStyle.solid,
                  ),
                ),
                child: _imagePath.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: Colors.orange,
                            size: 38,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _tr(
                              'Tambahkan Foto Tempat Makan',
                              'Add Dining Spot Photo',
                              'Tambih Poto Tempat Tuang',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tr(
                              'Ketuk untuk memilih dari Galeri atau Kamera',
                              'Tap to choose from Gallery or Camera',
                              'Pencét pikeun milih ti Galéri atanapi Kaméra',
                            ),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: AppImage(path: _imagePath, fit: BoxFit.cover),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.edit,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _imageName ??
                                        _tr('Ganti Foto', 'Change', 'Ganti'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr('Nama Tempat', 'Place Name', 'Nami Tempat'),
                _tr(
                  'Contoh: Warung Seblak Teh Rina',
                  'e.g. Warung Seblak Teh Rina',
                  'Conto: Warung Seblak Teh Rina',
                ),
                Icons.storefront_outlined,
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? _tr(
                      'Nama tempat minimal 3 karakter',
                      'Place name must be at least 3 characters',
                      'Nami tempat minimal 3 karakter',
                    )
                  : null,
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    dropdownColor: cardColor,
                    style: TextStyle(color: textColor, fontSize: 13.5),
                    decoration: _inputDeco(
                      _tr('Kategori', 'Category', 'Kategori'),
                      '',
                      Icons.restaurant_menu,
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedLocation,
                    dropdownColor: cardColor,
                    style: TextStyle(color: textColor, fontSize: 13.5),
                    decoration: _inputDeco(
                      _tr('Kawasan', 'Area', 'Wewengkon'),
                      '',
                      Icons.location_on_outlined,
                    ),
                    items: _locations
                        .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedLocation = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _addressController,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr('Alamat Lengkap', 'Full Address', 'Alamat Lengkep'),
                'Jl. Ir. H. Juanda No. 10, Bandung',
                Icons.map_outlined,
              ),
              validator: (v) => (v == null || v.trim().length < 5)
                  ? _tr(
                      'Alamat lengkap wajib diisi',
                      'Full address is required',
                      'Alamat lengkep wajib dieusi',
                    )
                  : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _priceController,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr('Kisaran Harga', 'Price Range', 'Rentang Pangaos'),
                'Rp15rb - Rp35rb',
                Icons.payments_outlined,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? _tr(
                      'Kisaran harga wajib diisi',
                      'Price range is required',
                      'Rentang pangaos wajib dieusi',
                    )
                  : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _hoursController,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr('Jam Buka', 'Opening Hours', 'Jam Buka'),
                '10.00 - 22.00 WIB',
                Icons.schedule_outlined,
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _mapsController,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr(
                  'Tautan Google Maps (opsional)',
                  'Google Maps Link (optional)',
                  'Tautan Google Maps (opsional)',
                ),
                'https://maps.google.com/...',
                Icons.link,
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _descController,
              maxLines: 3,
              style: TextStyle(color: textColor),
              decoration: _inputDeco(
                _tr('Deskripsi', 'Description', 'Déskripsi'),
                _tr(
                  'Ceritakan menu andalan & suasana tempat ini...',
                  'Describe signature dishes & atmosphere...',
                  'Caritakeun menu andalan tempat ieu...',
                ),
                Icons.notes_outlined,
              ),
            ),
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _submit,
                icon: Icon(
                  widget.admin ? Icons.publish : Icons.send_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                label: Text(
                  widget.admin
                      ? _tr('Simpan ke Katalog', 'Publish Place', 'Simpen')
                      : _tr(
                          'Kirim Pengajuan',
                          'Submit for Review',
                          'Kirim Pangajuan',
                        ),
                  style: const TextStyle(
                    color: Colors.white,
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
  }
}

// ============================= ADMIN PAGE (TASK B8) =============================

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  bool get _isDark => UserProfileData.isDarkMode;
  String _tr(String id, String en, [String? su]) =>
      UserProfileData.tr(id, en, su);

  void _openRejectDialog(PlaceSubmission sub) {
    final reasonController = TextEditingController();
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _tr('Alasan Penolakan', 'Rejection Reason', 'Alesan Panolakan'),
          style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
        ),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            hintText: _tr(
              'Contoh: alamat belum lengkap',
              'e.g. incomplete address',
              'Conto: alamat teu acan lengkep',
            ),
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 12.5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _tr('Batal', 'Cancel', 'Batal'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await AppStorageService.instance.rejectSubmission(
                sub.id,
                reasonController.text,
              );
              if (!mounted) return;
              showSuccess(
                context,
                _tr(
                  'Pengajuan ${sub.name} ditolak dan pengaju telah diberi notifikasi.',
                  'Submission ${sub.name} was rejected and notified.',
                  'Pangajuan ${sub.name} ditolak.',
                ),
              );
            },
            child: Text(
              _tr('Tolak', 'Reject', 'Tolak'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFB);
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        title: Text(
          _tr('Kelola Tempat Makan', 'Manage Places', 'Kokolakeun Tempat'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _tr(
              'Riwayat Verifikasi',
              'Verification History',
              'Riwayat Vérifikasi',
            ),
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const SubmissionHistoryPage(),
              ),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<PlaceSubmission>>(
        valueListenable: AppStorageService.instance.submissionsNotifier,
        builder: (builderContext, submissions, _) {
          final pending = submissions
              .where((s) => s.status == 'pending')
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const PlaceFormPage(admin: true),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: Text(
                    _tr(
                      'Tambah Tempat Makan',
                      'Add Dining Spot',
                      'Tambih Tempat Tuang',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              Text(
                '${_tr('Pengajuan Masuk', 'Pending Submissions', 'Pangajuan Lebet')} • ${pending.length}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              if (pending.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    _tr(
                      'Semua pengajuan pengguna sudah diverifikasi.',
                      'All user submissions have been verified.',
                      'Sadaya pangajuan parantos divérifikasi.',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                )
              else
                for (final sub in pending)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AppImage(
                                path: sub.imagePath,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sub.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${_tr('Diajukan oleh', 'Submitted by', 'Diajukeun ku')} ${sub.submittedByName}',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '${sub.address}\n${sub.category} • ${sub.location} • ${sub.priceRange}\n${sub.openHours}',
                                    style: TextStyle(
                                      color: textColor.withValues(alpha: 0.8),
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade600,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () async {
                                  await AppStorageService.instance
                                      .approveSubmission(sub.id);
                                  if (!mounted) return;
                                  setState(() {});
                                  showSuccess(
                                    this.context,
                                    _tr(
                                      '${sub.name} disetujui dan langsung tampil di katalog!',
                                      '${sub.name} approved and published to the catalog!',
                                      '${sub.name} disatujuan sareng tayang di katalog!',
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                label: Text(
                                  _tr('Setujui', 'Approve', 'Satujuan'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red.shade600,
                                  side: BorderSide(color: Colors.red.shade300),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => _openRejectDialog(sub),
                                icon: const Icon(Icons.close, size: 18),
                                label: Text(
                                  _tr('Tolak', 'Reject', 'Tolak'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

              const SizedBox(height: 20),
              Text(
                '${_tr('Katalog Tempat Makan', 'Catalog Places', 'Katalog Tempat Tuang')} • ${dummyRestaurants.length}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              for (final item in dummyRestaurants)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppImage(
                        path: item.imageUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      '${item.category} • ${item.location}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _isDark
                            ? Colors.green.withValues(alpha: 0.18)
                            : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _tr('Tayang', 'Live', 'Tayang'),
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
