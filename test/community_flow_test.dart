import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tubes_mobile_rongawi/features/community/demo_pages.dart';
import 'package:tubes_mobile_rongawi/features/maps/map_catalog.dart';
import 'package:tubes_mobile_rongawi/features/maps/maps.dart';
import 'package:tubes_mobile_rongawi/features/profile/edit_profile_page.dart';
import 'package:tubes_mobile_rongawi/features/reviews/forum_post.dart';
import 'package:tubes_mobile_rongawi/features/reviews/reviews_page.dart';
import 'package:tubes_mobile_rongawi/services/app_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Akun terpisah, verifikasi satu kali dan koordinat pengajuan', () async {
    final service = AppStorageService.instance;
    await service.init();
    const mail = 'penguji@example.test';
    expect((await service.login(mail, 'sample123')).$1, isFalse);
    await service.register(
      fullName: 'Penguji',
      email: mail,
      phone: '',
      location: 'Dago',
      password: 'sample123',
    );
    final sub = PlaceSubmission.fromJson({
      'name': 'Warung tes',
      'id': 'tes',
      'submittedByEmail': mail,
    });
    expect(service.requiresPassword(mail), isTrue);
    await expectLater(
      service.loginWithGoogle(name: 'Demo', email: mail, avatar: ''),
      throwsStateError,
    );
    await service.submitPlace(sub);
    expect(service.mySubmissions.single.id, 'tes');
    await expectLater(service.approveSubmission('tes'), throwsStateError);
    await expectLater(service.rejectSubmission('tes', ''), throwsStateError);
    await service.updateEmail('baru@example.test');
    expect(service.mySubmissions.single.id, 'tes');
    await service.logout();
    expect(service.mySubmissions, isEmpty);
    await service.register(
      fullName: 'Verifikator',
      email: 'other@example.test',
      phone: '',
      location: 'Dago',
      password: 'sample123',
    );
    expect(service.mySubmissions, isEmpty);
    UserProfileData.currentUser.role = 'admin';
    const point = LatLng(-6.901, 107.614);
    await service.updateSubmissionPin('tes', mapsLink(point));
    await service.approveSubmission('tes');
    await service.rejectSubmission('tes', '');
    final updated = service.submissionsNotifier.value.firstWhere(
      (s) => s.id == 'tes',
    );
    expect(updated.status, 'approved');
    expect(updated.toRestaurant().mapPoint, point);
    await service.logout();
  });

  test('Reaksi saling menggantikan dan dapat dibatalkan per akun', () async {
    final post = ForumPost(author: 'A', text: 'Tes', created: DateTime.now());
    post.vote('a', 1);
    post.vote('b', 1);
    post.vote('a', -1);
    expect(post.votes, {'a': -1, 'b': 1});
    post.vote('a', -1);
    expect(post.votes, {'b': 1});
  });

  testWidgets('Forum memulihkan postingan, komentar dan tidak suka', (
    tester,
  ) async {
    Future<void> open() async {
      await tester.pumpWidget(const MaterialApp(home: ReviewsPage()));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.enterText(
      find.byType(TextField).first,
      'Rekomendasi di Braga?',
    );
    await tester.pump();
    await tester.tap(find.text('Posting'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tidak suka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Komentar 0'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Coba kopi.');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim komentar'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await open();
    expect(find.text('Rekomendasi di Braga?'), findsOneWidget);
    expect(find.text('Komentar 1'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_down), findsOneWidget);
    expect((await ForumStore.load()).single.comments.single.text, 'Coba kopi.');
  });

  testWidgets('Ulasan berbintang dapat dibuka di Peta', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReviewsPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextField).last, 'Enak');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('4/5'), findsOneWidget);
    await tester.tap(find.byTooltip('Lihat rute'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(MapsPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Formulir dan admin memeriksa hak akses dan lokasi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final user = UserProfileData.currentUser;
    user.isLoggedIn = true;
    user.role = 'user';
    addTearDown(() {
      user.isLoggedIn = false;
      user.role = 'guest';
    });
    await tester.pumpWidget(const MaterialApp(home: AdminPage()));
    expect(find.text('Akun ini tidak memiliki akses.'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: PlaceFormPage()));
    await tester.pumpAndSettle();
    final button = find.text('Pilih lokasi di peta');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tapAt(const Offset(145, 310));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    await tester.tap(find.text('Gunakan titik ini'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    expect(find.textContaining('Ubah pin'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
