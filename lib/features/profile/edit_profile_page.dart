import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/top_toast.dart';
import '../../data/dummy_restaurants.dart';
import '../../services/app_storage_service.dart';
import '../../services/rongawi_cloud.dart';

/// Model data pengguna untuk berbagi state antar halaman (Bagian Orang 5)
class UserProfileData {
  String fullName;
  String email;
  String phone;
  String? _password;
  String location;
  String bio;
  String favoriteCategory;
  String avatarUrl;
  String? uploadedFileName;
  String? _language;
  String? _theme;
  bool? _isLoggedIn;
  String? _role;
  bool? _notificationsEnabled;
  bool? _autoLocation;

  String get password => _password ?? 'bandung123';
  set password(String value) => _password = value;

  String get language => _language == 'English' ? 'English' : 'Indonesia';
  set language(String value) {
    _language = value == 'English' ? 'English' : 'Indonesia';
    notifySettingsChanged();
  }

  String get theme => _theme ?? 'Light';
  set theme(String value) {
    _theme = value;
    notifySettingsChanged();
  }

  bool get isLoggedIn => _isLoggedIn ?? false;
  set isLoggedIn(bool value) {
    _isLoggedIn = value;
    notifySettingsChanged();
  }

  String get role => _role ?? 'guest';
  set role(String value) {
    _role = value;
    notifySettingsChanged();
  }

  bool get isAdmin => isLoggedIn && role == 'admin';

  bool get notificationsEnabled => _notificationsEnabled ?? true;
  set notificationsEnabled(bool value) {
    _notificationsEnabled = value;
    notifySettingsChanged();
  }

  bool get autoLocation => _autoLocation ?? false;
  set autoLocation(bool value) {
    _autoLocation = value;
    notifySettingsChanged();
  }

  bool get isDark => theme == 'Dark';

  /// Notifier global (aman terhadap Hot Reload) agar perubahan Theme & Language langsung memperbarui seluruh halaman
  static ValueNotifier<int>? _settingsNotifier;
  static ValueNotifier<int> get settingsNotifier =>
      _settingsNotifier ??= ValueNotifier<int>(0);

  static void notifySettingsChanged() {
    settingsNotifier.value++;
  }

  static bool get isDarkMode => currentUser.isDark;

  static String tr(String id, String en, [String? su]) {
    final lang = currentUser.language;
    if (lang == 'English') return en;
    return id;
  }

  UserProfileData({
    required this.fullName,
    required this.email,
    required this.phone,
    this._password = 'bandung123',
    required this.location,
    required this.bio,
    required this.favoriteCategory,
    required this.avatarUrl,
    this.uploadedFileName,
    this._language = 'Indonesia',
    this._theme = 'Light',
    this._isLoggedIn = false,
    this._role = 'guest',
    this._notificationsEnabled = true,
    this._autoLocation = false,
  });

  /// State global sederhana; default mulai dalam mode Guest sesuai saran asdos
  static UserProfileData currentUser = UserProfileData(
    fullName: 'Tamu Bandung Foodies',
    email: '',
    phone: '',
    password: '',
    location: 'Dago',
    bio: 'Jelajahi rekomendasi kuliner terbaik di Bandung. Masuk untuk mengajukan tempat dan terhubung dengan teman kuliner.',
    favoriteCategory: 'Seblak',
    avatarUrl: '',
    language: 'Indonesia',
    theme: 'Light',
    isLoggedIn: false,
    role: 'guest',
    notificationsEnabled: true,
    autoLocation: false,
  );
}

/// Halaman Edit Profile (Bagian Orang 5)
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;

  late String _selectedLocation;
  late String _selectedCategory;
  late String _selectedAvatar;
  String? _uploadedFileName;

  // Daftar lokasi Bandung tanpa 'Semua Lokasi'
  List<String> get _pilihanLokasi =>
      lokasiBandung.where((lok) => lok != 'Semua Lokasi').toList();

  // Daftar kategori kuliner tanpa 'Semua'
  List<String> get _pilihanKategori =>
      kategoriKuliner.where((kat) => kat != 'Semua').toList();

  @override
  void initState() {
    super.initState();
    final user = UserProfileData.currentUser;
    _nameController = TextEditingController(text: user.fullName);
    _bioController = TextEditingController(text: user.bio);

    _selectedLocation = _pilihanLokasi.contains(user.location)
        ? user.location
        : _pilihanLokasi.first;
    _selectedCategory = _pilihanKategori.contains(user.favoriteCategory)
        ? user.favoriteCategory
        : _pilihanKategori.first;
    _selectedAvatar = user.avatarUrl;
    _uploadedFileName = user.uploadedFileName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _bukaMenuUploadFoto() {
    final isDark = UserProfileData.currentUser.isDark;
    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final iconBg = isDark
        ? Colors.orange.withValues(alpha: 0.16)
        : Colors.orange.shade50;

    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                Text(
                  UserProfileData.tr(
                    'Upload Foto Profil',
                    'Upload Profile Photo',
                    'Unggah Poto Profil',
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
                    'Pilih sumber foto profil yang ingin kamu gunakan',
                    'Choose the source for your profile photo',
                    'Pilih sumber poto profil anu badé dianggo',
                  ),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.orange,
                    ),
                  ),
                  title: Text(
                    UserProfileData.tr(
                      'Pilih dari Galeri Perangkat',
                      'Choose from Gallery',
                      'Pilih ti Galéri',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    UserProfileData.tr(
                      'Upload file gambar (JPG / PNG) dari HP kamu',
                      'Upload image file (JPG / PNG) from your device',
                      'Unggah file gambar (JPG / PNG) ti HP anjeun',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pilihFileDariPerangkat(dariKamera: false);
                  },
                ),
                const Divider(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.orange,
                    ),
                  ),
                  title: Text(
                    UserProfileData.tr(
                      'Ambil Foto dengan Kamera',
                      'Take Photo with Camera',
                      'Poto nganggo Kaméra',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  subtitle: Text(
                    UserProfileData.tr(
                      'Gunakan kamera untuk mengambil foto baru',
                      'Use the camera to capture a new photo',
                      'Anggo kaméra pikeun nyandak poto énggal',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pilihFileDariPerangkat(dariKamera: true);
                  },
                ),
                if (_selectedAvatar.isNotEmpty) ...[
                  const Divider(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.red.withValues(alpha: 0.16)
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                    ),
                    title: Text(
                      UserProfileData.tr(
                        'Hapus Foto Profil',
                        'Remove Profile Photo',
                        'Hapus Poto Profil',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.red,
                      ),
                    ),
                    subtitle: Text(
                      UserProfileData.tr(
                        'Gunakan ikon profil standar tanpa foto',
                        'Use default profile icon without photo',
                        'Anggo ikon profil standar tanpa poto',
                      ),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() {
                        _selectedAvatar = '';
                        _uploadedFileName = null;
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pilihFileDariPerangkat({required bool dariKamera}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: dariKamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 78,
        maxWidth: 960,
        maxHeight: 960,
      );
      if (picked == null || !mounted) return;

      setState(() {
        _selectedAvatar = picked.path;
        _uploadedFileName = picked.name;
      });

      showTopToast(
        context,
        UserProfileData.tr(
          'Foto ${picked.name} berhasil dipilih',
          'Photo ${picked.name} selected',
          'Poto ${picked.name} hasil dipilih',
        ),
        backgroundColor: Colors.orange.shade800,
        icon: Icons.photo_outlined,
      );
    } catch (_) {
      if (!mounted) return;
      showTopToast(
        context,
        UserProfileData.tr(
          'Tidak dapat membuka kamera atau galeri pada perangkat ini.',
          'Unable to open camera or gallery on this device.',
          'Teu tiasa muka kaméra atanapi galéri dina alat ieu.',
        ),
        backgroundColor: Colors.red.shade600,
        icon: Icons.error_outline,
      );
    }
  }

  bool _saving = false;
  Future<void> _simpanProfil() async {
    if (_saving) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _saving = true);
      final user = UserProfileData.currentUser;
      user.fullName = _nameController.text.trim();
      user.bio = _bioController.text.trim();
      user.location = _selectedLocation;
      user.favoriteCategory = _selectedCategory;
      user.avatarUrl = _selectedAvatar;
      user.uploadedFileName = _uploadedFileName;
      try {
        await AppStorageService.instance.persistCurrentUser();
      } catch (e) {
        if (mounted) {
          setState(() => _saving = false);
          showTopToast(
            context,
            cloudError(e),
            backgroundColor: Colors.red,
            icon: Icons.error_outline,
          );
        }
        return;
      }

      if (!mounted) return;
      showTopToast(
        context,
        UserProfileData.tr(
          'Profil berhasil diperbarui!',
          'Profile updated successfully!',
          'Profil hasil dianyarkeun!',
        ),
        backgroundColor: Colors.green.shade600,
        icon: Icons.check_circle,
      );

      if (ModalRoute.of(context)?.isCurrent == true &&
          Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = UserProfileData.currentUser;
    final isDark = user.isDark;
    final lang = user.language;

    String tr(String id, String en, [String? su]) {
      if (lang == 'English') return en;
      return id;
    }

    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final fieldFill = isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: CircleAvatar(
              backgroundColor: fieldFill,
              child: Icon(Icons.chevron_left, color: textColor),
            ),
          ),
        ),
        title: Text(
          tr('Edit Profil', 'Edit Profile', 'Édit Profil'),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Bagian Upload Foto Profil Sendiri (Langsung Pencet Foto)
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _bukaMenuUploadFoto,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.amber.shade600,
                                  width: 2.5,
                                ),
                              ),
                              child: ClipOval(
                                child: AppImage(
                                  path: _selectedAvatar,
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  fallback: Container(
                                    width: 100,
                                    height: 100,
                                    color: Colors.orange.shade50,
                                    child: const Icon(
                                      Icons.person,
                                      size: 48,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Positioned(
                              bottom: 0,
                              right: 0,
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: Colors.orange,
                                child: Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_uploadedFileName != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'File: $_uploadedFileName',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 2. Form Informasi Profil (Tanpa Email & Telepon)
                Text(
                  tr(
                    'Informasi Profil',
                    'Profile Information',
                    'Inpormasi Profil',
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 14),

                _buildFieldLabel(
                  tr('Nama Lengkap', 'Full Name', 'Nami Lengkep'),
                  textColor,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  style: TextStyle(color: textColor),
                  decoration: _buildInputDecoration(
                    hintText: tr(
                      'Masukkan nama lengkap',
                      'Enter full name',
                      'Lebetkeun nami lengkep',
                    ),
                    icon: Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return tr(
                        'Nama lengkap tidak boleh kosong',
                        'Full name cannot be empty',
                        'Nami lengkep teu kénging kosong',
                      );
                    }
                    if (value.trim().length < 3) {
                      return tr(
                        'Nama minimal 3 karakter',
                        'Name must be at least 3 characters',
                        'Nami minimal 3 karakter',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 3. Pilihan Lokasi di Bandung
                _buildFieldLabel(
                  tr(
                    'Kawasan Domisili di Bandung',
                    'Area in Bandung',
                    'Wewengkon di Bandung',
                  ),
                  textColor,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: fieldFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButton<String>(
                          value: _selectedLocation,
                          dropdownColor: fieldFill,
                          isExpanded: true,
                          underline: const SizedBox(),
                          items: _pilihanLokasi.map((lokasi) {
                            return DropdownMenuItem<String>(
                              value: lokasi,
                              child: Text(
                                '$lokasi, Bandung',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              setState(() {
                                _selectedLocation = newValue;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Bio Singkat
                _buildFieldLabel(
                  tr(
                    'Bio Kuliner (opsional)',
                    'Culinary Bio (optional)',
                    'Bio Kuliner (opsional)',
                  ),
                  textColor,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _bioController,
                  maxLines: 3,
                  style: TextStyle(color: textColor),
                  decoration: _buildInputDecoration(
                    hintText: tr(
                      'Ceritakan selera kulinermu di Bandung...',
                      'Share your culinary taste in Bandung...',
                      'Caritakeun karesep kuliner anjeun di Bandung...',
                    ),
                    icon: Icons.edit_note_outlined,
                  ),
                ),
                const SizedBox(height: 18),

                // 5. Kategori Kuliner Favorit (Menggunakan CategoryChip proyek)
                _buildFieldLabel(
                  tr(
                    'Kuliner Favorit Utama',
                    'Favorite Culinary Category',
                    'Kuliner Karesep Utama',
                  ),
                  textColor,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _pilihanKategori.map((kategori) {
                    return CategoryChip(
                      label: kategori,
                      isSelected: _selectedCategory == kategori,
                      onTap: () {
                        setState(() {
                          _selectedCategory = kategori;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),

                // 6. Tombol Simpan & Batal
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saving ? null : _simpanProfil,
                    child: Text(
                      tr(
                        'Simpan Perubahan',
                        'Save Changes',
                        'Simpen Parobahan',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      tr('Batal', 'Cancel', 'Batal'),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, [Color? color]) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: color ?? Colors.black87,
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData icon,
  }) {
    final isDark = UserProfileData.currentUser.isDark;
    final fillColor = isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
      prefixIcon: Icon(icon, color: Colors.orange, size: 20),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }
}
