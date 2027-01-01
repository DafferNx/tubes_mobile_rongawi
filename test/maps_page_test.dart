import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tubes_mobile_rongawi/data/dummy_restaurants.dart';
import 'package:tubes_mobile_rongawi/features/maps/maps_page.dart';

void main() {
  testWidgets('Tujuan tanpa koordinat menawarkan peta dan Google Maps', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final place = dummyRestaurants.first.copyWith(address: 'Cabang baru');
    await tester.pumpWidget(
      MaterialApp(home: MapsPage(initialRestaurant: place, active: false)),
    );
    await tester.pump();
    expect(find.text('Rute perjalanan'), findsOneWidget);
    expect(find.text('Gunakan Google Maps'), findsOneWidget);
    await tester.tap(find.text('Pilih titik tujuan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Gunakan titik ini'), findsOneWidget);
    await tester.tapAt(const Offset(195, 320));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    await tester.tap(find.text('Gunakan titik ini'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byTooltip('Sesuaikan titik tujuan'), findsOneWidget);
    await tester.tap(find.byTooltip('Batalkan perubahan pin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Pilih titik tujuan').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
