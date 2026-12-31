import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes_mobile_rongawi/features/maps/route_panel.dart';

void main() {
  Widget layout(double height) => MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          const Expanded(child: SizedBox.expand(key: ValueKey('map'))),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: RoutePanel(
              bottomInset: 80,
              summary: const Text('Ringkasan'),
              onResizeEnd: () {},
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: const Text('Detail'),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  testWidgets(
    'Tinggi rute mengikuti isi dan tidak membesar saat ditarik ke atas',
    (tester) async {
      await tester.pumpWidget(layout(120));
      final card = find.byType(RoutePanel);
      final original = tester.getSize(card).height;
      expect(original, lessThan(250));
      await tester.drag(card, const Offset(0, -230));
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, original);
      await tester.drag(
        card,
        const Offset(0, 160),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(tester.getSize(card).height, lessThan(original));
      await tester.drag(card, const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, original);
    },
  );
  testWidgets(
    'Panel bisa menyusut dan konten panjang bisa digulir tanpa menutup peta',
    (tester) async {
      await tester.pumpWidget(layout(700));
      expect(
        tester.getSize(find.byKey(const ValueKey('map'))).height,
        greaterThanOrEqualTo(240),
      );
      final before = tester.getTopLeft(find.text('Detail'));
      await tester.drag(find.byType(RoutePanel), const Offset(0, -140));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Detail')).dy, lessThan(before.dy));
      await tester.pumpWidget(layout(80));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(RoutePanel)).height, lessThan(210));
    },
  );
}
