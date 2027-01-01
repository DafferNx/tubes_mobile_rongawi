import 'package:material_ui/material_ui.dart';

import '../../services/rongawi_cloud.dart';

import 'package:geolocator/geolocator.dart';

import '../../core/widgets/app_image.dart';
import '../../core/widgets/top_toast.dart';
import '../../navigation/main_scaffold.dart';
import '../../services/app_storage_service.dart';
import '../../services/notification_service.dart';

import '../auth/login_page.dart';
import '../community/demo_pages.dart';
import '../community/submission_history_page.dart';
import '../reviews/reviews_page.dart';
import 'edit_profile_page.dart';

/// Halaman Profile Pengguna (Bagian Orang 5)
/// Terhubung pada tab Profile di BottomNavigationBar (MainScaffold)
final _zeroReviews = ValueNotifier<int>(0);

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String get _cacheSize =>
      '${(PaintingBinding.instance.imageCache.currentSizeBytes / 1048576).toStringAsFixed(1)} MB';

  bool get _isDark => UserProfileData.currentUser.isDark;
  String get _lang => UserProfileData.currentUser.language;
  bool get _notifPromo => UserProfileData.currentUser.notificationsEnabled;
  bool get _autoLocation => UserProfileData.currentUser.autoLocation;

  String _tr(String id, String en, [String? su]) {
    if (_lang == 'English') return en;
    return id;
  }

  void _requireLogin(String featureName, VoidCallback onAllowed) {
    if (UserProfileData.currentUser.isLoggedIn) {
      onAllowed();
      return;
    }

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _isDark
                    ? Colors.orange.withValues(alpha: 0.16)
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.lock_person_outlined,
                color: Colors.orange,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _tr('Login Diperlukan', 'Sign In Required', 'Peryogi Lebet'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          _tr(
            'Untuk menggunakan fitur $featureName, silakan masuk ke akun Bandung Foodies terlebih dahulu.',
            'Please sign in to your Bandung Foodies account to use $featureName.',
            'Pikeun nganggo fitur $featureName, mangga lebet heula ka akun Bandung Foodies.',
          ),
          style: TextStyle(fontSize: 13.5, color: textColor, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _tr('Nanti Saja', 'Maybe Later', 'Engké Waé'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
              );
            },
            child: Text(
              _tr('Masuk', 'Sign In', 'Lebet'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleNotifikasi(bool value) async {
    if (value) {
      if (!await NotificationService.instance.requestPermission()) {
        if (mounted) {
          showTopToast(
            context,
            'Izin notifikasi belum aktif.',
            backgroundColor: Colors.orange,
            icon: Icons.notifications_off,
          );
        }
        return;
      }
      UserProfileData.currentUser.notificationsEnabled = true;
      await AppStorageService.instance.persistCurrentUser();
      await NotificationService.instance.showNotification(
        title: 'Bandung Foodies',
        body: _tr(
          'Notifikasi kuliner aktif! Kamu akan menerima info pengajuan & kuliner baru.',
          'Culinary notifications enabled! You will receive submission & new spot updates.',
          'Notifikasi kuliner aktip! Anjeun bakal nampi béja pangajuan & kuliner énggal.',
        ),
      );
      if (mounted) {
        setState(() {});
        _tampilkanNotifikasiSukses(
          _tr(
            'Notifikasi HP berhasil diaktifkan',
            'Device notifications enabled',
            'Notifikasi HP hasil diaktipkeun',
          ),
        );
      }
    } else {
      UserProfileData.currentUser.notificationsEnabled = false;
      await AppStorageService.instance.persistCurrentUser();
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _toggleLokasiOtomatis(bool value) async {
    if (!value) {
      UserProfileData.currentUser.autoLocation = false;
      await AppStorageService.instance.persistCurrentUser();
      if (mounted) setState(() {});
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        _showSettingsDialog(
          title: _tr(
            'Layanan Lokasi Nonaktif',
            'Location Service Disabled',
            'Layanan Lokasi Nonaktif',
          ),
          message: _tr(
            'Aktifkan GPS / layanan lokasi di pengaturan HP agar aplikasi bisa mendeteksi kuliner terdekat.',
            'Enable GPS / location services in device settings to detect nearby culinary spots.',
            'Aktipkeun GPS di pangaturan HP pikeun mendeteksi kuliner caket.',
          ),
          actionLabel: _tr(
            'Buka Pengaturan',
            'Open Settings',
            'Buka Pangaturan',
          ),
          onOpen: () => Geolocator.openLocationSettings(),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showSettingsDialog(
          title: _tr(
            'Izin Lokasi Ditolak Permanen',
            'Location Permission Permanently Denied',
            'Idin Lokasi Ditolak Permanén',
          ),
          message: _tr(
            'Buka pengaturan aplikasi untuk mengizinkan akses lokasi Bandung Foodies.',
            'Open app settings to grant location permission for Bandung Foodies.',
            'Buka pangaturan aplikasi pikeun ngidinan aksés lokasi.',
          ),
          actionLabel: _tr('Pengaturan Aplikasi', 'App Settings', 'Pangaturan'),
          onOpen: () => Geolocator.openAppSettings(),
        );
        return;
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        UserProfileData.currentUser.autoLocation = true;
        await AppStorageService.instance.persistCurrentUser();
        if (mounted) {
          setState(() {});
          _tampilkanNotifikasiSukses(
            _tr(
              'Izin lokasi aktif! Rekomendasi terdekat siap digunakan.',
              'Location enabled! Nearby recommendations are ready.',
              'Idin lokasi aktip! Rékoméndasi caket siap dianggo.',
            ),
          );
        }
      } else {
        UserProfileData.currentUser.autoLocation = false;
        await AppStorageService.instance.persistCurrentUser();
        if (mounted) {
          setState(() {});
          showTopToast(
            context,
            _tr(
              'Izin lokasi ditolak oleh pengguna.',
              'Location permission was denied.',
              'Idin lokasi ditolak ku pamaké.',
            ),
            backgroundColor: Colors.orange.shade800,
            icon: Icons.location_off_outlined,
          );
        }
      }
    } catch (_) {
      UserProfileData.currentUser.autoLocation = false;
      await AppStorageService.instance.persistCurrentUser();
      if (mounted) {
        setState(() {});
        showTopToast(
          context,
          _tr(
            'Tidak dapat meminta izin lokasi pada perangkat ini.',
            'Unable to request location permission on this device.',
            'Teu tiasa nyuhunkeun idin lokasi dina alat ieu.',
          ),
          backgroundColor: Colors.red.shade600,
          icon: Icons.error_outline,
        );
      }
    }
  }

  void _showSettingsDialog({
    required String title,
    required String message,
    required String actionLabel,
    required Future<bool> Function() onOpen,
  }) {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: textColor,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(fontSize: 13.5, color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _tr('Tutup', 'Close', 'Tutup'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await onOpen();
            },
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _bukaEditProfil() async {
    final diperbarui = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const EditProfilePage()),
    );

    if (diperbarui == true && mounted) {
      setState(() {});
    }
  }

  void _bukaDialogUbahEmail() {
    final user = UserProfileData.currentUser;
    final emailController = TextEditingController(text: user.email);
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.email_outlined,
                      color: Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ubah Email',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Email Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _buildInputDecoration(
                          hintText: 'Masukkan email baru',
                          icon: Icons.email_outlined,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email tidak boleh kosong';
                          }
                          if (!value.contains('@') || !value.contains('.')) {
                            return 'Masukkan format email yang valid';
                          }
                          if (AppStorageService.instance.emailTaken(value)) {
                            return 'Email sudah terdaftar';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Konfirmasi Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: _buildInputDecoration(
                          hintText: 'Masukkan password akunmu',
                          icon: Icons.lock_outline,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 18,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (!AppStorageService.instance.passwordProvider) {
                            return null;
                          }
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi untuk keamanan';
                          }
                          if (value.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          if (AppStorageService.instance.cloud == null &&
                              value != UserProfileData.currentUser.password) {
                            return 'Password tidak sesuai';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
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
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext);
                      try {
                        await AppStorageService.instance.cloud?.reauthenticate(
                          passwordController.text,
                        );
                        await AppStorageService.instance.updateEmail(
                          emailController.text.trim(),
                        );
                      } catch (e) {
                        if (mounted) {
                          showTopToast(
                            this.context,
                            cloudError(e),
                            backgroundColor: Colors.red,
                            icon: Icons.error_outline,
                          );
                        }
                        return;
                      }
                      if (!mounted) return;
                      setState(() {});
                      _tampilkanNotifikasiSukses(
                        _tr(
                          'Periksa email baru untuk verifikasi, lalu masuk kembali.',
                          'Verify the new email and sign in again.',
                          'Alamat email hasil diganti!',
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Simpan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _bukaDialogUbahTelepon() {
    final user = UserProfileData.currentUser;
    final phoneController = TextEditingController(text: user.phone);
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.phone_outlined,
                      color: Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ubah Nomor Telepon',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nomor Telepon Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _buildInputDecoration(
                          hintText: 'Contoh: 081234567890',
                          icon: Icons.phone_outlined,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nomor telepon wajib diisi';
                          }
                          if (value.trim().length < 10) {
                            return 'Nomor telepon minimal 10 digit';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Konfirmasi Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: _buildInputDecoration(
                          hintText: 'Masukkan password akunmu',
                          icon: Icons.lock_outline,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 18,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (!AppStorageService.instance.passwordProvider) {
                            return null;
                          }
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi untuk keamanan';
                          }
                          if (value.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          if (AppStorageService.instance.cloud == null &&
                              value != UserProfileData.currentUser.password) {
                            return 'Password tidak sesuai';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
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
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext);
                      try {
                        await AppStorageService.instance.cloud?.reauthenticate(
                          passwordController.text,
                        );
                        await AppStorageService.instance.updatePhone(
                          phoneController.text.trim(),
                        );
                      } catch (e) {
                        if (mounted) {
                          showTopToast(
                            this.context,
                            cloudError(e),
                            backgroundColor: Colors.red,
                            icon: Icons.error_outline,
                          );
                        }
                        return;
                      }
                      if (!mounted) return;
                      setState(() {});
                      _tampilkanNotifikasiSukses(
                        _tr(
                          'Nomor telepon berhasil diperbarui!',
                          'Phone number updated!',
                          'Nomor telepon hasil dianyarkeun!',
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Simpan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _bukaDialogGantiPassword() {
    final oldPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lock_reset,
                      color: Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ganti Password',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (AppStorageService.instance.passwordProvider) ...[
                        const Text(
                          'Password Saat Ini',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: oldPassController,
                          obscureText: obscureOld,
                          decoration: _buildInputDecoration(
                            hintText: 'Masukkan password lama',
                            icon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              onPressed: () {
                                setDialogState(() {
                                  obscureOld = !obscureOld;
                                });
                              },
                              icon: Icon(
                                obscureOld
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey,
                                size: 18,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password lama wajib diisi';
                            }
                            if (value.length < 6) {
                              return 'Password minimal 6 karakter';
                            }
                            if (AppStorageService.instance.cloud == null &&
                                value != UserProfileData.currentUser.password) {
                              return 'Password tidak sesuai';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      const Text(
                        'Password Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: newPassController,
                        obscureText: obscureNew,
                        decoration: _buildInputDecoration(
                          hintText: 'Minimal 6 karakter',
                          icon: Icons.key_outlined,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                obscureNew = !obscureNew;
                              });
                            },
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 18,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password baru wajib diisi';
                          }
                          if (value.length < 6) {
                            return 'Password baru minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Konfirmasi Password Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: confirmPassController,
                        obscureText: obscureConfirm,
                        decoration: _buildInputDecoration(
                          hintText: 'Ulangi password baru',
                          icon: Icons.verified_user_outlined,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                obscureConfirm = !obscureConfirm;
                              });
                            },
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 18,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Konfirmasi password wajib diisi';
                          }
                          if (value != newPassController.text) {
                            return 'Konfirmasi password tidak cocok';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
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
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext);
                      try {
                        await AppStorageService.instance.cloud?.reauthenticate(
                          oldPassController.text,
                        );
                        await AppStorageService.instance.updatePassword(
                          newPassController.text,
                        );
                      } catch (e) {
                        if (mounted) {
                          showTopToast(
                            this.context,
                            cloudError(e),
                            backgroundColor: Colors.red,
                            icon: Icons.error_outline,
                          );
                        }
                        return;
                      }
                      if (!mounted) return;
                      _tampilkanNotifikasiSukses(
                        _tr(
                          'Password berhasil diperbarui!',
                          'Password updated successfully!',
                          'Password hasil dianyarkeun!',
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Simpan Password',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _tampilkanNotifikasiSukses(String pesan) {
    showTopToast(
      context,
      pesan,
      backgroundColor: Colors.green.shade600,
      icon: Icons.check_circle,
    );
  }

  void _bukaPilihanBahasa() {
    final daftarBahasa = [
      {'label': 'Indonesia', 'sub': 'Bahasa Indonesia'},
      {'label': 'English', 'sub': 'English'},
    ];

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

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
                  _tr('Pilih Bahasa', 'Select Language', 'Pilih Basa'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                ...daftarBahasa.map((item) {
                  final nama = item['label']!;
                  final aktif = _lang == nama;
                  return Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: aktif
                            ? Colors.orange
                            : Colors.orange.shade50,
                        child: Icon(
                          Icons.language,
                          color: aktif ? Colors.white : Colors.orange,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        nama,
                        style: TextStyle(
                          fontWeight: aktif ? FontWeight.bold : FontWeight.w500,
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        item['sub']!,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      trailing: aktif
                          ? const Icon(Icons.check_circle, color: Colors.orange)
                          : null,
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        setState(() {
                          UserProfileData.currentUser.language = nama;
                        });
                        await AppStorageService.instance.persistCurrentUser();
                        if (!mounted) return;
                        _tampilkanNotifikasiSukses(
                          _tr(
                            'Bahasa diubah ke $nama',
                            'Language changed to $nama',
                            'Basa diganti ka $nama',
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _bukaPilihanTema() {
    final daftarTema = [
      {
        'label': 'Light',
        'sub': _tr('Tampilan terang', 'Bright appearance', 'Pidangan caang'),
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'label': 'Dark',
        'sub': _tr(
          'Tampilan gelap nyaman di mata',
          'Dark appearance easy on the eyes',
          'Pidangan poék nyaman dina soca',
        ),
        'icon': Icons.dark_mode_outlined,
      },
    ];

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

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
                  _tr('Pilih Tema', 'Select Theme', 'Pilih Téma'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                ...daftarTema.map((item) {
                  final nama = item['label'] as String;
                  final aktif = UserProfileData.currentUser.theme == nama;
                  return Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: aktif
                            ? Colors.orange
                            : Colors.orange.shade50,
                        child: Icon(
                          item['icon'] as IconData,
                          color: aktif ? Colors.white : Colors.orange,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        nama,
                        style: TextStyle(
                          fontWeight: aktif ? FontWeight.bold : FontWeight.w500,
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        item['sub'] as String,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      trailing: aktif
                          ? const Icon(Icons.check_circle, color: Colors.orange)
                          : null,
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        setState(() {
                          UserProfileData.currentUser.theme = nama;
                        });
                        await AppStorageService.instance.persistCurrentUser();
                        if (!mounted) return;
                        _tampilkanNotifikasiSukses(
                          _tr(
                            'Tema diubah ke $nama',
                            'Theme changed to $nama',
                            'Téma diganti ka $nama',
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _bukaHalamanFaq() {
    final daftarFaq = [
      {
        'q': _tr(
          'Apa itu aplikasi Bandung Foodies?',
          'What is Bandung Foodies?',
          'Naon ari aplikasi Bandung Foodies?',
        ),
        'a': _tr(
          'Bandung Foodies adalah panduan kuliner lokal untuk menemukan seblak, bakso, mie ayam, rumah makan Sunda, dan cafe terbaik di berbagai kawasan Bandung.',
          'Bandung Foodies is a local culinary guide to discover the best seblak, meatballs, noodles, Sundanese restaurants, and cafes around Bandung.',
          'Bandung Foodies nyaéta panduan kuliner lokal pikeun manggihan seblak, baso, mie ayam, rumah makan Sunda, sareng cafe pangsaéna di Bandung.',
        ),
      },
      {
        'q': _tr(
          'Bagaimana cara menyimpan tempat makan ke Favorit?',
          'How do I save a restaurant to Favorites?',
          'Kumaha cara nyimpen tempat tuang ka Karesep?',
        ),
        'a': _tr(
          'Kamu cukup menekan ikon hati berwarna oranye pada kartu tempat makan di halaman Home atau Search.',
          'Simply tap the orange heart icon on any food card on the Home or Search page.',
          'Cekap pencét ikon haté warna oranyeu dina kartu tempat tuang di kaca Home atanapi Search.',
        ),
      },
      {
        'q': _tr(
          'Apakah rute di menu Maps memerlukan GPS aktif?',
          'Does the route in Maps require active GPS?',
          'Naha rute dina Maps peryogi GPS aktif?',
        ),
        'a': _tr(
          'Gunakan GPS untuk navigasi langsung atau tekan lama pada peta untuk memilih titik awal. Perhitungan rute memerlukan internet.',
          'Use GPS for live navigation or long press the map to set a starting point. Routing requires internet.',
          'Anggo GPS atanapi pencét lila dina peta pikeun milih titik awal. Rute peryogi internét.',
        ),
      },
      {
        'q': _tr(
          'Bagaimana cara mengubah email atau password akun?',
          'How do I change my account email or password?',
          'Kumaha cara ngaganti email atanapi password akun?',
        ),
        'a': _tr(
          'Kamu bisa masuk ke bagian Keamanan Akun di halaman Profil, lalu pilih menu Ubah Email atau Ganti Password.',
          'Go to the Account Security section on the Profile page, then select Change Email or Change Password.',
          'Lebet ka bagian Kaamanan Akun di kaca Profil, teras pilih menu Ganti Email atanapi Ganti Password.',
        ),
      },
    ];

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final cardBg = _isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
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
                    'FAQ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _tr(
                      'Jawaban cepat seputar penggunaan Bandung Foodies',
                      'Quick answers about using Bandung Foodies',
                      'Jawaban gancang ngeunaan Bandung Foodies',
                    ),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: daftarFaq.length,
                      separatorBuilder: (_, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final item = daftarFaq[index];
                        return Container(
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: ExpansionTile(
                            iconColor: Colors.orange,
                            collapsedIconColor: Colors.grey,
                            title: Text(
                              item['q']!,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: textColor,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              14,
                            ),
                            children: [
                              Text(
                                item['a']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textColor,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _bukaInfoDokumen({
    required String judul,
    required String subjudul,
    required List<Map<String, String>> poin,
  }) {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final cardBg = _isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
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
                    judul,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subjudul,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: poin.length,
                      separatorBuilder: (_, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (_, index) {
                        final item = poin[index];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['judul']!,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item['isi']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textColor,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _konfirmasiClearCache() {
    if (PaintingBinding.instance.imageCache.currentSizeBytes == 0) {
      _tampilkanNotifikasiSukses(
        _tr(
          'Cache aplikasi sudah bersih (0.0 MB).',
          'App cache is already clean (0.0 MB).',
          'Cache aplikasi atos beresih (0.0 MB).',
        ),
      );
      return;
    }

    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: sheetBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.cleaning_services_outlined,
                  color: Colors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Clear Cache',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            _tr(
              'Hapus file sementara sebesar $_cacheSize? Data profil dan akun kamu tidak akan terhapus.',
              'Delete $_cacheSize of temporary files? Your profile and account data will not be deleted.',
              'Hapus file saheulaanan ageungna $_cacheSize? Data profil sareng akun moal kahapus.',
            ),
            style: TextStyle(fontSize: 13, color: textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                _tr('Batal', 'Cancel', 'Batal'),
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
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
              onPressed: () {
                final ukuranLama = _cacheSize;
                setState(PaintingBinding.instance.imageCache.clear);
                Navigator.pop(dialogContext);
                _tampilkanNotifikasiSukses(
                  _tr(
                    'Berhasil membersihkan cache sebesar $ukuranLama!',
                    'Successfully cleared $ukuranLama of cache!',
                    'Hasil meresihan cache ageungna $ukuranLama!',
                  ),
                );
              },
              child: Text(
                _tr('Bersihkan', 'Clear', 'Beresihan'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _konfirmasiLogout() {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: sheetBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.logout, color: Colors.red, size: 22),
              const SizedBox(width: 8),
              Text(
                'Logout',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: textColor,
                ),
              ),
            ],
          ),
          content: Text(
            _tr(
              'Apakah kamu yakin ingin keluar dari akun Bandung Foodies?',
              'Are you sure you want to log out of Bandung Foodies?',
              'Naha anjeun yakin badé kaluar ti akun Bandung Foodies?',
            ),
            style: TextStyle(fontSize: 14, color: textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                _tr('Batal', 'Cancel', 'Batal'),
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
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
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  await AppStorageService.instance.logout();
                } catch (e) {
                  if (mounted) {
                    showTopToast(
                      context,
                      cloudError(e),
                      icon: Icons.error_outline,
                      backgroundColor: Colors.red,
                    );
                  }
                  return;
                }
                if (!mounted) return;
                showTopToast(
                  context,
                  _tr(
                    'Berhasil keluar dari akun.',
                    'Successfully logged out.',
                    'Hasil kaluar ti akun.',
                  ),
                  backgroundColor: Colors.orange.shade800,
                  icon: Icons.logout,
                );
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const MainScaffold()),
                  (route) => false,
                );
              },
              child: Text(
                _tr('Ya, Keluar', 'Yes, Logout', 'Muhun, Kaluar'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _konfirmasiHapusAkun() {
    final sheetBg = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: sheetBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.delete_forever_outlined,
                color: Colors.red,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _tr('Hapus Akun', 'Delete Account', 'Hapus Akun'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            _tr(
              'Hapus akun, profil, pertemanan, favorit, ulasan, komentar, dan riwayat pengajuan secara permanen? Tempat yang sudah terbit tetap ada di katalog.',
              'Permanently delete your account, profile, friendships, favorites, reviews, comments and submissions? Published places will remain in the catalog.',
              'Tindakan ieu sipatna permanén. Sadaya data profil, ulasan, sareng karesep anjeun bakal dihapus. Naha anjeun yakin badé ngahapus akun?',
            ),
            style: TextStyle(fontSize: 13.5, color: textColor, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                _tr('Batal', 'Cancel', 'Batal'),
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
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
                try {
                  await AppStorageService.instance.deleteCurrentAccount();
                } catch (e) {
                  if (mounted) {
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
                  _tr(
                    'Akun kamu telah berhasil dihapus.',
                    'Your account has been permanently deleted.',
                    'Akun anjeun parantos hasil dihapus.',
                  ),
                  backgroundColor: Colors.red.shade700,
                  icon: Icons.delete_forever_outlined,
                );
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const MainScaffold()),
                  (route) => false,
                );
              },
              child: Text(
                _tr('Hapus Permanen', 'Delete Permanently', 'Hapus Permanén'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = UserProfileData.currentUser;
    final bgColor = _isDark ? const Color(0xFF121212) : Colors.white;
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final shadowColor = _isDark
        ? Colors.black.withValues(alpha: 0.35)
        : Colors.grey.shade200;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Kartu Profil (atau Kartu Tamu / Guest jika belum login)
              if (!user.isLoggedIn)
                _buildGuestCard(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  shadowColor: shadowColor,
                  textColor: textColor,
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _bukaEditProfil,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.amber.shade600,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: AppImage(
                                  path: user.avatarUrl,
                                  width: 54,
                                  height: 54,
                                  fit: BoxFit.cover,
                                  fallback: Container(
                                    width: 54,
                                    height: 54,
                                    color: Colors.orange.shade50,
                                    child: const Icon(
                                      Icons.person,
                                      size: 30,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    user.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        color: Colors.orange,
                                        size: 12,
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: Text(
                                          user.location == 'Bandung'
                                              ? 'Bandung'
                                              : '${user.location}, Bandung',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _isDark
                                    ? Colors.orange.withValues(alpha: 0.16)
                                    : Colors.orange.shade50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.edit_outlined,
                                color: Colors.orange,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 18),

              // 3. Statistik Kuliner Pengguna
              Row(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<List<FavoriteRecord>>(
                      valueListenable:
                          AppStorageService.instance.favoritesNotifier,
                      builder: (context, _, _) => _buildStatCard(
                        icon: Icons.favorite,
                        iconColor: Colors.red,
                        bgColor: Colors.red.shade50,
                        value:
                            '${AppStorageService.instance.currentUserFavoriteCount}',
                        label: _tr('Favorit', 'Favorites', 'Karesep'),
                        onTap: () {
                          MainScaffold.showFavorites(context);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ValueListenableBuilder<int>(
                      valueListenable:
                          AppStorageService.instance.cloud?.reviewCount ??
                          _zeroReviews,
                      builder: (context, count, _) => _buildStatCard(
                        icon: Icons.rate_review,
                        iconColor: Colors.amber.shade800,
                        bgColor: Colors.amber.shade50,
                        value: '$count',
                        label: _tr('Ulasan', 'Reviews', 'Ulasan'),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ReviewsPage(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.restaurant_menu,
                      iconColor: Colors.teal,
                      bgColor: Colors.teal.shade50,
                      value: user.favoriteCategory.isEmpty
                          ? 'Semua'
                          : user.favoriteCategory,
                      label: _tr(
                        'Selera Utama',
                        'Top Craving',
                        'Karesep Utama',
                      ),
                      onTap: () {
                        MainScaffold.showSearch(
                          context,
                          category: user.favoriteCategory,
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // 3. Komunitas & Kontribusi (Admin hanya muncul jika role == admin)
              Text(
                _tr(
                  'Komunitas & Kontribusi',
                  'Community & Contributions',
                  'Komunitas & Kontribusi',
                ),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildMenuTile(
                      icon: Icons.people_outline,
                      title: _tr(
                        'Teman Kuliner',
                        'Culinary Friends',
                        'Réncang Kuliner',
                      ),
                      subtitle: _tr(
                        'Cari teman, salin kode, atau terima permintaan',
                        'Find friends and see spot recommendations',
                        'Milari réncang sareng rékoméndasi kuliner',
                      ),
                      onTap: () => _requireLogin(
                        _tr(
                          'Teman Kuliner',
                          'Culinary Friends',
                          'Réncang Kuliner',
                        ),
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const FriendsPage(),
                          ),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildMenuTile(
                      icon: Icons.add_location_alt_outlined,
                      title: _tr(
                        'Ajukan Tempat Makan',
                        'Submit a Dining Spot',
                        'Ajukeun Tempat Tuang',
                      ),
                      subtitle: _tr(
                        'Rekomendasikan tempat untuk ditinjau admin',
                        'Recommend a place for admin review',
                        'Rékoméndasikeun tempat pikeun ditinjau admin',
                      ),
                      onTap: () => _requireLogin(
                        _tr(
                          'Ajukan Tempat Makan',
                          'Submit a Dining Spot',
                          'Ajukeun Tempat Tuang',
                        ),
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const PlaceFormPage(),
                          ),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: borderColor),
                    ValueListenableBuilder<List<PlaceSubmission>>(
                      valueListenable:
                          AppStorageService.instance.submissionsNotifier,
                      builder: (context, submissions, _) {
                        return _buildMenuTile(
                          icon: Icons.history_rounded,
                          title: _tr(
                            'Riwayat Pengajuan',
                            'Submission History',
                            'Riwayat Pangajuan',
                          ),
                          subtitle: _tr(
                            'Lihat status semua pengajuan tempat makanmu',
                            'View status of all your place submissions',
                            'Tingali status sadaya pangajuan anjeun',
                          ),
                          trailingBadge:
                              '${AppStorageService.instance.mySubmissions.length}',
                          onTap: () => _requireLogin(
                            _tr(
                              'Riwayat Pengajuan',
                              'Submission History',
                              'Riwayat Pangajuan',
                            ),
                            () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const SubmissionHistoryPage(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (user.isAdmin) ...[
                      Divider(height: 1, color: borderColor),
                      ValueListenableBuilder<List<PlaceSubmission>>(
                        valueListenable:
                            AppStorageService.instance.submissionsNotifier,
                        builder: (context, submissions, _) {
                          final pending = submissions
                              .where((s) => s.status == 'pending')
                              .length;
                          return _buildMenuTile(
                            icon: Icons.admin_panel_settings_outlined,
                            title: _tr(
                              'Kelola Tempat Makan',
                              'Manage Places',
                              'Kokolakeun Tempat',
                            ),
                            subtitle: _tr(
                              'Katalog dan verifikasi pengajuan pengguna',
                              'Catalog and verify user submissions',
                              'Katalog sareng vérifikasi pangajuan pamaké',
                            ),
                            trailingBadge: pending > 0 ? '$pending' : null,
                            badgeColor: Colors.red.shade600,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const AdminPage(),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // 4. Keamanan Akun (hanya tampil saat sudah login)
              if (user.isLoggedIn) ...[
                Text(
                  _tr('Keamanan Akun', 'Account Security', 'Kaamanan Akun'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildMenuTile(
                        icon: Icons.email_outlined,
                        title: _tr('Ubah Email', 'Change Email', 'Ganti Email'),
                        subtitle: user.email,
                        onTap: _bukaDialogUbahEmail,
                      ),
                      Divider(height: 1, color: borderColor),
                      _buildMenuTile(
                        icon: Icons.phone_android_outlined,
                        title: _tr(
                          'Ubah Nomor Telepon',
                          'Change Phone Number',
                          'Ganti Nomor Telepon',
                        ),
                        subtitle: user.phone,
                        onTap: _bukaDialogUbahTelepon,
                      ),
                      Divider(height: 1, color: borderColor),
                      _buildMenuTile(
                        icon: Icons.lock_outline,
                        title: _tr(
                          'Ganti Password',
                          'Change Password',
                          'Ganti Password',
                        ),
                        subtitle: _tr(
                          'Perbarui password keamanan akun kamu',
                          'Update your account security password',
                          'Anyarkeun password kaamanan akun anjeun',
                        ),
                        onTap: _bukaDialogGantiPassword,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // 5. Preferensi (Language, Theme, Notifications, Location)
              Text(
                _tr('Preferensi', 'Preferences', 'Preferénsi'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildMenuTile(
                      icon: Icons.language_outlined,
                      title: 'Language',
                      subtitle: user.language,
                      onTap: _bukaPilihanBahasa,
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildMenuTile(
                      icon: Icons.palette_outlined,
                      title: 'Theme',
                      subtitle: user.theme,
                      onTap: _bukaPilihanTema,
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildSwitchTile(
                      icon: Icons.notifications_active_outlined,
                      title: _tr(
                        'Notifikasi Kuliner',
                        'Culinary Notifications',
                        'Notifikasi Kuliner',
                      ),
                      subtitle: _tr(
                        'Info tempat makan baru & kuliner hits Bandung',
                        'New dining spots & trending food in Bandung',
                        'Inpormasi tempat tuang énggal di Bandung',
                      ),
                      value: _notifPromo,
                      onChanged: _toggleNotifikasi,
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildSwitchTile(
                      icon: Icons.my_location_outlined,
                      title: _tr(
                        'Lokasi Otomatis',
                        'Auto Location',
                        'Lokasi Otomatis',
                      ),
                      subtitle: _tr(
                        'Rekomendasikan kuliner terdekat di Bandung',
                        'Recommend nearby culinary spots in Bandung',
                        'Rekomendasikeun kuliner pangcaketna di Bandung',
                      ),
                      value: _autoLocation,
                      onChanged: _toggleLokasiOtomatis,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6. Bantuan & Informasi (FAQ, Terms of Use, Privacy Policy)
              Text(
                _tr(
                  'Bantuan & Informasi',
                  'Help & Information',
                  'Bantuan & Inpormasi',
                ),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildMenuTile(
                      icon: Icons.help_outline,
                      title: 'FAQ',
                      subtitle: _tr(
                        'Panduan penggunaan & tanya jawab aplikasi',
                        'Usage guide & frequently asked questions',
                        'Panduan pamakéan & tanya jawab aplikasi',
                      ),
                      onTap: _bukaHalamanFaq,
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildMenuTile(
                      icon: Icons.description_outlined,
                      title: 'Terms of Use',
                      subtitle: _tr(
                        'Syarat dan ketentuan layanan Bandung Foodies',
                        'Bandung Foodies terms and conditions of service',
                        'Syarat sareng katangtosan layanan Bandung Foodies',
                      ),
                      onTap: () {
                        _bukaInfoDokumen(
                          judul: 'Terms of Use',
                          subjudul: _tr(
                            'Ketentuan penggunaan aplikasi Bandung Foodies',
                            'Terms of use for Bandung Foodies application',
                            'Katangtosan pamakéan aplikasi Bandung Foodies',
                          ),
                          poin: [
                            {
                              'judul': _tr(
                                '1. Penggunaan Layanan',
                                '1. Use of Service',
                                '1. Pamakéan Layanan',
                              ),
                              'isi': _tr(
                                'Aplikasi Bandung Foodies disediakan untuk membantu pengguna mencari informasi tempat kuliner, ulasan, dan rute di kawasan Bandung.',
                                'Bandung Foodies is provided to help users find culinary spots, reviews, and routes across Bandung.',
                                'Aplikasi Bandung Foodies disadiakeun pikeun ngabantosan pamaké milarian tempat kuliner, ulasan, sareng rute di Bandung.',
                              ),
                            },
                            {
                              'judul': _tr(
                                '2. Etika Ulasan & Komentar',
                                '2. Review & Comment Ethics',
                                '2. Étika Ulasan & Koméntar',
                              ),
                              'isi': _tr(
                                'Pengguna wajib memberikan ulasan kuliner secara jujur, sopan, dan tidak mengandung unsur SARA maupun ujaran kebencian.',
                                'Users must provide honest, polite culinary reviews free from hate speech or offensive content.',
                                'Pamaké wajib masihan ulasan kuliner sacara jujur sareng sopan.',
                              ),
                            },
                            {
                              'judul': _tr(
                                '3. Keakuratan Informasi Kuliner',
                                '3. Culinary Information Accuracy',
                                '3. Kaakuratan Inpormasi Kuliner',
                              ),
                              'isi': _tr(
                                'Rentang harga dan jam operasional tempat makan disajikan sebagai referensi dan dapat berubah sewaktu-waktu sesuai kebijakan pemilik resto.',
                                'Price ranges and opening hours are provided for reference and may change according to restaurant policies.',
                                'Rentang pangaos sareng jam buka disajikeun salaku réferénsi.',
                              ),
                            },
                          ],
                        );
                      },
                    ),
                    Divider(height: 1, color: borderColor),
                    _buildMenuTile(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      subtitle: _tr(
                        'Kebijakan privasi & perlindungan data pengguna',
                        'Privacy policy & user data protection',
                        'Kabijakan privasi & panangtayungan data pamaké',
                      ),
                      onTap: () {
                        _bukaInfoDokumen(
                          judul: 'Privacy Policy',
                          subjudul: _tr(
                            'Bagaimana Bandung Foodies menjaga privasi datamu',
                            'How Bandung Foodies protects your data privacy',
                            'Kumaha Bandung Foodies ngajaga privasi data anjeun',
                          ),
                          poin: [
                            {
                              'judul': _tr(
                                '1. Data Profil Pengguna',
                                '1. User Profile Data',
                                '1. Data Profil Pamaké',
                              ),
                              'isi': _tr(
                                'Informasi seperti nama, email, nomor telepon, dan preferensi kuliner disimpan secara aman hanya untuk keperluan personalisasi akunmu.',
                                'Information such as name, email, phone number, and culinary preferences are stored securely to personalize your account.',
                                'Inpormasi sapertos nami, email, nomor telepon, sareng karesep kuliner disimpen sacara aman.',
                              ),
                            },
                            {
                              'judul': _tr(
                                '2. Privasi Lokasi',
                                '2. Location Privacy',
                                '2. Privasi Lokasi',
                              ),
                              'isi': _tr(
                                'Data kawasan Bandung yang kamu pilih digunakan untuk memfilter rekomendasi kuliner terdekat dan tidak dibagikan ke pihak ketiga.',
                                'Your selected Bandung area is used to filter nearby culinary recommendations and is not shared with third parties.',
                                'Data wewengkon Bandung anu dipilih dianggo pikeun nyaring rekomendasi kuliner caket.',
                              ),
                            },
                            {
                              'judul': _tr(
                                '3. Keamanan Akun',
                                '3. Account Security',
                                '3. Kaamanan Akun',
                              ),
                              'isi': _tr(
                                'Kamu memiliki kendali penuh untuk mengubah email, nomor telepon, password, maupun menghapus cache aplikasi kapan saja.',
                                'You have full control to update your email, phone number, password, or clear app cache at any time.',
                                'Anjeun gaduh kadali pinuh pikeun ngaganti email, nomor telepon, password, atanapi meresihan cache.',
                              ),
                            },
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 7. Penyimpanan & Clear Cache
              Text(
                _tr('Penyimpanan', 'Storage', 'Panyimpenan'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: _konfirmasiClearCache,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _isDark
                            ? Colors.orange.withValues(alpha: 0.15)
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.cleaning_services_outlined,
                        color: Colors.orange,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Clear Cache',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: textColor,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        'Bersihkan cache gambar di memori',
                        'Clear cached images from memory',
                        'Hapus data gambar & pilarian saheulaanan',
                      ),
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _cacheSize == '0.0 MB'
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _cacheSize,
                        style: TextStyle(
                          color: _cacheSize == '0.0 MB'
                              ? Colors.green.shade700
                              : Colors.orange.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 8. Tombol Logout & Hapus Akun (hanya tampil saat sudah login)
              if (user.isLoggedIn) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      backgroundColor: _isDark
                          ? Colors.red.withValues(alpha: 0.12)
                          : Colors.red.shade50,
                      side: BorderSide(
                        color: _isDark
                            ? Colors.red.shade900
                            : Colors.red.shade200,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _konfirmasiLogout,
                    icon: const Icon(Icons.logout, size: 20),
                    label: const Text(
                      'Logout',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 9. Teks kecil merah Delete Account di paling bawah (bukan button)
                Center(
                  child: GestureDetector(
                    onTap: _konfirmasiHapusAkun,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Text(
                        _tr('Hapus Akun', 'Delete Account', 'Hapus Akun'),
                        style: TextStyle(
                          color: Colors.red.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 95),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;
    final shadowColor = _isDark
        ? Colors.black.withValues(alpha: 0.35)
        : Colors.grey.shade200;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestCard({
    required Color cardColor,
    required Color borderColor,
    required Color shadowColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isDark
                  ? Colors.orange.withValues(alpha: 0.16)
                  : Colors.orange.shade50,
              border: Border.all(color: Colors.amber.shade600, width: 2),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 26,
              color: Colors.orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _tr('Masuk ke Akun', 'Sign In'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _tr(
                    'Simpan profil & ajukan tempat makan',
                    'Save profile & submit spots',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
              );
            },
            child: Text(
              _tr('Masuk', 'Sign In'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? trailingBadge,
    Color? badgeColor,
  }) {
    final textColor = _isDark ? Colors.white : Colors.black87;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _isDark
                ? Colors.orange.withValues(alpha: 0.15)
                : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.orange, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: textColor,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.grey, fontSize: 11),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingBadge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor ?? Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  trailingBadge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final textColor = _isDark ? Colors.white : Colors.black87;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _isDark
                ? Colors.orange.withValues(alpha: 0.15)
                : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.orange, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: textColor,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.grey, fontSize: 11),
        ),
        trailing: Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: Colors.orange,
          onChanged: onChanged,
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final fillColor = _isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100;
    final borderColor = _isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
      prefixIcon: Icon(icon, color: Colors.orange, size: 18),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
