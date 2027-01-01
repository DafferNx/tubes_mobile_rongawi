import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tubes_mobile_rongawi/data/dummy_restaurants.dart';
import 'package:tubes_mobile_rongawi/features/maps/location_detail_page.dart';
import 'package:tubes_mobile_rongawi/features/favorites/favorites_page.dart';
import 'package:tubes_mobile_rongawi/services/app_storage_service.dart';

import 'package:tubes_mobile_rongawi/features/restaurant/restaurant_detail_page.dart';

void main() {
  testWidgets('Menu dan galeri mengikuti data restoran di layar kecil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final item = Restaurant.fromJson({
      ...dummyRestaurants.first.toJson(),
      'menu': [
        {
          'name': 'Menu khusus',
          'price': 'Rp 25.000',
          'description': 'Hidangan pilihan',
        },
      ],
      'gallery': ['assets/images/image_01.jpg'],
    });
    expect(item.copyWith().gallery.single, 'assets/images/image_01.jpg');
    await tester.pumpWidget(
      MaterialApp(home: RestaurantDetailPage(restaurant: item)),
    );
    final menu = find.text('Menu khusus');
    await tester.dragUntilVisible(
      menu,
      find.byType(Scaffold),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Hidangan pilihan'), findsOneWidget);
    expect(find.text('Belum ada catatan.'), findsOneWidget);
  });
  testWidgets('Favorit tamu dari Peta bertahan dan bisa dihapus di Favorit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStorageService.instance;
    await store.init();
    final item = dummyRestaurants.first;
    await tester.pumpWidget(
      MaterialApp(home: LocationDetailPage(restaurant: item)),
    );
    final save = find.text('Simpan ke favorit');
    await tester.scrollUntilVisible(save, 180);
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Hapus dari favorit'), findsOneWidget);
    store.favoritesNotifier.value = [];
    store.restoreGuestFavorites();
    expect(store.getFavoriteRestaurants().single.name, item.name);
    await tester.pumpWidget(const MaterialApp(home: FavoritesPage()));
    expect(find.text(item.name), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus dari favorit'));
    await tester.pumpAndSettle();
    store.restoreGuestFavorites();
    expect(store.isFavorite(item.name), isFalse);
    expect(find.text('Belum ada tempat favorit'), findsOneWidget);
  });
}
