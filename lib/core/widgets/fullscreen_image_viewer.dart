import 'package:material_ui/material_ui.dart';

import '../../features/profile/edit_profile_page.dart';
import 'app_image.dart';

/// Tampilan gambar fullscreen dengan dukungan pinch-to-zoom, double-tap zoom,
/// pan, dan swipe galeri (Bagian Orang 2).
class FullscreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String? title;
  final String? heroTagPrefix;

  const FullscreenImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.title,
    this.heroTagPrefix,
  });

  static Future<void> open(
    BuildContext context, {
    required List<String> images,
    int initialIndex = 0,
    String? title,
    String? heroTagPrefix,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullscreenImageViewer(
              images: images,
              initialIndex: initialIndex,
              title: title,
              heroTagPrefix: heroTagPrefix,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  State<FullscreenImageViewer> createState() => _FullscreenImageViewerState();
}

class _FullscreenImageViewerState extends State<FullscreenImageViewer> {
  late final PageController _pageController;
  late final List<TransformationController> _transformControllers;
  late int _currentIndex;
  double _currentScale = 1.0;

  @override
  void initState() {
    super.initState();
    final safeInitial = widget.images.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.images.length - 1);
    _currentIndex = safeInitial;
    _pageController = PageController(initialPage: safeInitial);
    _transformControllers = List.generate(
      widget.images.length,
      (_) => TransformationController(),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _transformControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetZoom([int? index]) {
    final target = index ?? _currentIndex;
    if (target < 0 || target >= _transformControllers.length) return;
    _transformControllers[target].value = Matrix4.identity();
    if (target == _currentIndex && mounted) {
      setState(() => _currentScale = 1.0);
    }
  }

  void _handleDoubleTap(int index, TapDownDetails details) {
    final controller = _transformControllers[index];
    final current = controller.value.getMaxScaleOnAxis();
    if (current > 1.2) {
      controller.value = Matrix4.identity();
      setState(() => _currentScale = 1.0);
    } else {
      const targetScale = 2.6;
      final tapPos = details.localPosition;
      final matrix = Matrix4.identity()
        ..translateByDouble(
          -tapPos.dx * (targetScale - 1),
          -tapPos.dy * (targetScale - 1),
          0,
          1,
        )
        ..scaleByDouble(targetScale, targetScale, targetScale, 1);
      controller.value = matrix;
      setState(() => _currentScale = targetScale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final hasMultiple = images.length > 1;
    final isZoomed = _currentScale > 1.02;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            physics: isZoomed
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            itemCount: images.length,
            onPageChanged: (index) {
              _resetZoom(_currentIndex);
              setState(() {
                _currentIndex = index;
                _currentScale = 1.0;
              });
            },
            itemBuilder: (context, index) {
              final imgPath = images[index];
              final controller = _transformControllers[index];
              TapDownDetails? lastTapDetails;

              Widget imageWidget = AppImage(
                path: imgPath,
                fit: BoxFit.contain,
                fallbackIcon: Icons.broken_image_outlined,
                fallbackIconSize: 56,
              );

              if (widget.heroTagPrefix != null) {
                imageWidget = Hero(
                  tag: '${widget.heroTagPrefix}_$index',
                  child: imageWidget,
                );
              }

              return GestureDetector(
                onDoubleTapDown: (details) => lastTapDetails = details,
                onDoubleTap: () {
                  if (lastTapDetails != null) {
                    _handleDoubleTap(index, lastTapDetails!);
                  }
                },
                child: InteractiveViewer(
                  transformationController: controller,
                  minScale: 1.0,
                  maxScale: 4.5,
                  panEnabled: true,
                  scaleEnabled: true,
                  onInteractionUpdate: (_) {
                    final scale = controller.value.getMaxScaleOnAxis();
                    if ((scale - _currentScale).abs() > 0.02) {
                      setState(() => _currentScale = scale);
                    }
                  },
                  onInteractionEnd: (_) {
                    final scale = controller.value.getMaxScaleOnAxis();
                    setState(() => _currentScale = scale);
                  },
                  child: Center(
                    child: SizedBox.expand(child: imageWidget),
                  ),
                ),
              );
            },
          ),

          // Top bar (close, title, counter, reset zoom)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black.withValues(alpha: 0.55),
                    child: IconButton(
                      tooltip: UserProfileData.tr('Tutup', 'Close', 'Tutup'),
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.title != null && widget.title!.isNotEmpty)
                          Text(
                            widget.title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        Text(
                          isZoomed
                              ? UserProfileData.tr(
                                  'Zoom ${_currentScale.toStringAsFixed(1)}x • Ketuk 2x untuk reset',
                                  'Zoom ${_currentScale.toStringAsFixed(1)}x • Double tap to reset',
                                )
                              : UserProfileData.tr(
                                  'Cubit atau ketuk 2x untuk memperbesar',
                                  'Pinch or double tap to zoom',
                                ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isZoomed) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _resetZoom(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.orange.withValues(alpha: 0.85),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: const Icon(Icons.zoom_out_map, size: 16),
                      label: Text(
                        UserProfileData.tr('Reset', 'Reset', 'Reset'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (hasMultiple) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom thumbnail selector when multiple images exist
          if (hasMultiple)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.75),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SizedBox(
                    height: 58,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final selected = index == _currentIndex;
                        return GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic,
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? Colors.orange
                                    : Colors.white.withValues(alpha: 0.35),
                                width: selected ? 2.5 : 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: AppImage(
                                path: images[index],
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
