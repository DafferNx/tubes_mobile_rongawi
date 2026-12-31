import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// A scrollable panel with the same drag behaviour for touch and mouse.
/// Wheel events have no drag sequence, so handle those before Scrollable.
class MapPanel extends StatefulWidget {
  const MapPanel({
    super.key,
    required this.controller,
    required this.restingSize,
    required this.child,
  });
  final DraggableScrollableController controller;
  final double restingSize;
  final Widget child;

  @override
  State<MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<MapPanel> {
  static const low = .18, high = .91;
  final _wheel = Stopwatch();
  // Flutter treats a new list identity as a new snap configuration and
  // cancels the current drag. Keep the list stable across extent updates.
  late List<double> _stops = [widget.restingSize];

  @override
  void didUpdateWidget(MapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restingSize != widget.restingSize) {
      _stops = [widget.restingSize];
    }
  }

  DraggableScrollableController get sheet => widget.controller;

  void wheel(
    PointerSignalEvent event,
    ScrollController scroll, {
    bool handle = false,
  }) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (!mounted || !sheet.isAttached || !scroll.hasClients) return;
      final dy = event.scrollDelta.dy;
      final full = sheet.size >= high - .001;
      if (!handle && full) {
        scroll.position.pointerScroll(dy);
        return;
      }
      if (_wheel.isRunning && _wheel.elapsedMilliseconds < 300) return;
      _wheel
        ..reset()
        ..start();
      if (scroll.offset != 0) scroll.jumpTo(0);
      final target = handle && dy > 0
          ? (full ? widget.restingSize : low)
          : full
          ? widget.restingSize
          : high;
      sheet.animateTo(
        target,
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return ScrollConfiguration(
      behavior: behavior.copyWith(
        dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse},
        scrollbars: false,
      ),
      child: DraggableScrollableSheet(
        controller: sheet,
        minChildSize: low,
        maxChildSize: high,
        initialChildSize: widget.restingSize,
        snap: true,
        snapSizes: _stops,
        builder: (context, scroll) => Material(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xff202124)
              : Colors.white,
          elevation: 12,
          shadowColor: Colors.black38,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              controller: scroll,
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerSignal: (e) => wheel(e, scroll),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    children: [
                      Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerSignal: (e) => wheel(e, scroll, handle: true),
                        child: MouseRegion(
                          cursor: SystemMouseCursors.grab,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => sheet.animateTo(
                              sheet.size > .7 ? widget.restingSize : high,
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                            ),
                            child: SizedBox(
                              height: 25,
                              width: double.infinity,
                              child: Center(
                                child: Container(
                                  width: 44,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: const Color(0xffc4c9cf),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                        child: widget.child,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
