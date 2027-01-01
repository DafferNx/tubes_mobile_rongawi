import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes_mobile_rongawi/features/maps/map_panel.dart';
import 'package:tubes_mobile_rongawi/features/maps/maps.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  test('GPS menolak data lama dan akurasi rendah', () {
    Position fix(double radius, int age) => Position(
      longitude: 107.61,
      latitude: -6.91,
      timestamp: DateTime.now().subtract(Duration(seconds: age)),
      accuracy: radius,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    expect(fastFix(fix(5, 1)), isTrue);
    expect(fastFix(fix(15, 1)), isFalse);
    expect(fastFix(fix(5, 7)), isFalse);
    expect(usableFix(fix(5, 1)), isTrue);
    expect(usableFix(fix(5, 60)), isFalse);
    expect(usableFix(fix(100, 0)), isFalse);
    expect(usableFix(fix(0, 0)), isFalse);
  });

  for (final input in ['mouse', 'touch', 'wheel']) {
    testWidgets('Panel expands on $input while parent rebuilds', (
      tester,
    ) async {
      final controller = DraggableScrollableController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, refresh) =>
                  NotificationListener<DraggableScrollableNotification>(
                    onNotification: (_) {
                      refresh(() {});
                      return false;
                    },
                    child: MapPanel(
                      controller: controller,
                      restingSize: .46,
                      child: Column(
                        children: List.generate(
                          12,
                          (i) =>
                              ListTile(title: Text('Tempat $i'), onTap: () {}),
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        ),
      );
      const point = Offset(400, 440);
      if (input == 'wheel') {
        await tester.sendEventToBinding(
          const PointerScrollEvent(
            position: point,
            scrollDelta: Offset(0, -60),
          ),
        );
      } else {
        final gesture = await tester.startGesture(
          point,
          kind: input == 'mouse'
              ? PointerDeviceKind.mouse
              : PointerDeviceKind.touch,
        );
        for (int i = 0; i < 15; i++) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 25));
        }
        await gesture.up();
      }
      await tester.pumpAndSettle();
      expect(controller.size, closeTo(.91, .001));
      if (input == 'wheel') {
        final before = tester.getTopLeft(find.text('Tempat 1'));
        await tester.sendEventToBinding(
          const PointerScrollEvent(position: point, scrollDelta: Offset(0, 90)),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Tempat 1')).dy,
          lessThan(before.dy),
        );
      }
    });
  }
}
