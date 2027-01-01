import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tubes_mobile_rongawi/navigation/main_scaffold.dart';
import 'package:tubes_mobile_rongawi/services/app_storage_service.dart';
import 'package:tubes_mobile_rongawi/features/profile/edit_profile_page.dart';
import 'package:tubes_mobile_rongawi/features/profile/profile_page.dart';
import 'package:tubes_mobile_rongawi/features/auth/login_page.dart';
import 'package:tubes_mobile_rongawi/features/home/home_page.dart';

import 'package:tubes_mobile_rongawi/features/community/demo_pages.dart';

void main() {
  testWidgets(
    'Teman Kuliner mencari kode, mengirim, membatalkan dan menerima',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = AppStorageService.instance;
      await store.init();
      store.resetForTesting();
      await tester.pumpWidget(const MaterialApp(home: FriendsPage()));
      final search = find.byType(TextField);
      await tester.enterText(search, '@andikuliner');
      await tester.pumpAndSettle();
      expect(find.text('Andi Saputra'), findsOneWidget);
      expect(find.text('Bima Pratama'), findsNothing);
      Future<void> action(String label) async {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      }

      await action('Tambah');
      expect(find.text('Menunggu persetujuan'), findsOneWidget);
      await action('Batalkan');
      expect(find.text('Tambah'), findsOneWidget);
      await tester.enterText(search, 'Salsa');
      await tester.pumpAndSettle();
      await action('Terima');
      expect(
        store.friendsNotifier.value
            .singleWhere((f) => f.name == 'Salsa Nabila')
            .status,
        'friend',
      );
    },
  );
  testWidgets(
    'Login, back di tab Profil, bio kosong dan logout tetap menyisakan Beranda',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = AppStorageService.instance;
      await store.init();
      await store.register(
        fullName: 'Penguji',
        email: 'tester@example.test',
        phone: '',
        location: 'Dago',
        password: 'Sample123!',
      );
      await store.logout();
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const MaterialApp(home: MainScaffold()));
      await tester.pumpAndSettle();
      await tap('Profil');
      await tap('Masuk');
      expect(find.byType(LoginPage), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'tester@example.test',
      );
      await tester.enterText(find.byType(TextFormField).last, 'Sample123!');
      await tap('Masuk');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      await tap('Profil');
      void edit() {
        Navigator.of(tester.element(find.byType(ProfilePage))).push(
          MaterialPageRoute<bool>(builder: (_) => const EditProfilePage()),
        );
      }

      edit();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      await tap('Beranda');
      expect(find.byType(HomePage), findsOneWidget);
      await tap('Profil');
      edit();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '');
      await tap('Simpan Perubahan');
      expect(UserProfileData.currentUser.bio, isEmpty);
      expect(find.byType(ProfilePage), findsOneWidget);
      await tap('Logout');
      await tap('Ya, Keluar');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(UserProfileData.currentUser.isLoggedIn, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
