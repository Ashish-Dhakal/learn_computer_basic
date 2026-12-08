import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';

/// Shows a chapter or content image.
/// A full http(s) link is loaded from the network (live content). Any other value is
/// a bundled asset path (test content).
class RemoteImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  const RemoteImage({super.key, required this.src, this.fit = BoxFit.contain});

  bool get _isNetwork {
    final uri = Uri.tryParse(src);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  bool get _isSvg => src.toLowerCase().split('?').first.endsWith('.svg');

  @override
  Widget build(BuildContext context) {
    if (_isNetwork) {
      if (_isSvg) {
        return SvgPicture.network(
          src,
          fit: fit,
          placeholderBuilder: (_) => _loading(),
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
      return Image.network(
        src,
        fit: fit,
        loadingBuilder: (context, child, progress) => progress == null ? child : _loading(),
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    if (_isSvg) {
      return SvgPicture.asset(src, fit: fit, placeholderBuilder: (_) => _loading());
    }
    return Image.asset(src, fit: fit, errorBuilder: (_, _, _) => _placeholder());
  }

  Widget _loading() => const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
        ),
      );

  Widget _placeholder() => const Center(
        child: Icon(Icons.image_outlined, color: AppColors.muted, size: 40),
      );
}
