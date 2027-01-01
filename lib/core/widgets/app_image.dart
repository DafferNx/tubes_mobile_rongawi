import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Shared image widget supporting asset paths, network URLs, and local files
/// picked via `image_picker`.
class AppImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  const AppImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
    this.fallbackIcon = Icons.restaurant,
    this.fallbackIconSize = 32,
  });

  Widget _buildFallback() {
    if (fallback != null) return fallback!;
    return Container(
      width: width,
      height: height,
      color: Colors.orange.withValues(alpha: 0.12),
      child: Center(
        child: Icon(fallbackIcon, size: fallbackIconSize, color: Colors.orange),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      return _buildFallback();
    }

    if (trimmed.startsWith('data:image/')) {
      try {
        return Image.memory(
          base64Decode(trimmed.split(',').last),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _buildFallback(),
        );
      } on FormatException {
        return _buildFallback();
      }
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      // Storage Emulator returns a URL relative to the device that uploaded it.
      // Android Virtual Device and USB reverse use different loopback hosts.
      final uri = Uri.tryParse(trimmed);
      final local =
          kDebugMode &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          uri != null &&
          uri.port == 9199 &&
          const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(uri.host);
      return Image.network(
        local
            ? uri
                  .replace(
                    host: const bool.fromEnvironment('FIREBASE_USB')
                        ? '127.0.0.1'
                        : '10.0.2.2',
                  )
                  .toString()
            : trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    }

    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    }

    if (!kIsWeb) {
      try {
        final file = File(trimmed);
        if (file.existsSync()) {
          return Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          );
        }
      } catch (_) {
        return _buildFallback();
      }
    }

    return _buildFallback();
  }
}
