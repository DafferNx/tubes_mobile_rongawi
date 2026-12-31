import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Unlike the nearby list, a route has a short, variable amount of content.
/// Lay it out at natural height and scroll only when the map needs the space.
class RoutePanel extends StatefulWidget {
  const RoutePanel({
    super.key,
    required this.bottomInset,
    required this.summary,
    required this.child,
    required this.onResizeEnd,
  });

  final double bottomInset;
  final Widget summary;
  final Widget child;
  final VoidCallback onResizeEnd;

  @override
  State<RoutePanel> createState() => _RoutePanelState();
}

class _RoutePanelState extends State<RoutePanel> {
  final scroll = ScrollController();
  bool compact = false;
  double drag = 0;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void collapse(bool value) {
    if (compact == value) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => compact = value);
  }

  void endDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() > 300 || drag.abs() > 18) {
      collapse(velocity.abs() > 300 ? velocity > 0 : drag > 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    final canDrag = ScrollConfiguration.of(context).dragDevices;
    return Listener(
      onPointerSignal: (e) {
        if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
        if (scroll.hasClients && scroll.position.maxScrollExtent > 0) return;
        collapse(e.scrollDelta.dy > 0);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => drag = 0,
        onVerticalDragUpdate: (d) => drag += d.delta.dy,
        onVerticalDragEnd: endDrag,
        child: Material(
          elevation: 8,
          shadowColor: Colors.black26,
          color: Theme.of(context).scaffoldBackgroundColor,
          child: AnimatedSize(
            alignment: Alignment.topCenter,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            onEnd: widget.onResizeEnd,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: compact ? 'Buka detail rute' : 'Ringkas rute',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => collapse(!compact),
                      child: SizedBox(
                        height: 26,
                        width: double.infinity,
                        child: Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xffb9c0c9),
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Flexible(
                  child: ScrollConfiguration(
                    behavior: behavior.copyWith(
                      dragDevices: {...canDrag, PointerDeviceKind.mouse},
                    ),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      controller: scroll,
                      padding: EdgeInsets.fromLTRB(
                        18,
                        0,
                        18,
                        widget.bottomInset + 10,
                      ),
                      child: compact
                          ? InkWell(
                              onTap: () => collapse(false),
                              child: widget.summary,
                            )
                          : widget.child,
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
}
