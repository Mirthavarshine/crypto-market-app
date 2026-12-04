import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Round coin icon.
///
/// Tries a free public icon set (jsDelivr CDN). Binance doesn't provide
/// icons, and newer coins aren't in that set, so on any loading error we fall
/// back to the Figma-style letter monogram. The UI never shows a broken image.
class CoinAvatar extends StatelessWidget {
  const CoinAvatar({super.key, required this.baseAsset, this.size = 36});

  final String baseAsset;
  final double size;

  static String _iconUrl(String asset) =>
      'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color/'
      '${asset.toLowerCase()}.png';

  @override
  Widget build(BuildContext context) {
    final pixelSize = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: Image.network(
          _iconUrl(baseAsset),
          // Decode at display size, not the full 128px, to save memory.
          cacheWidth: pixelSize,
          fit: BoxFit.cover,
          // Show the monogram while loading and if loading fails (e.g. 404).
          frameBuilder: (context, child, frame, wasSyncLoaded) => frame == null
              ? _Monogram(baseAsset: baseAsset, size: size)
              : child,
          errorBuilder: (_, _, _) =>
              _Monogram(baseAsset: baseAsset, size: size),
        ),
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  const _Monogram({required this.baseAsset, required this.size});

  final String baseAsset;
  final double size;

  // Tints from the Figma rows (BTC orange, ETH periwinkle, SOL teal, …).
  static const _palette = [
    Color(0xFFF5A524),
    Color(0xFF8FA2FF),
    Color(0xFF4FD1C5),
    Color(0xFFB8C1D1),
    Color(0xFFE8C547),
    Color(0xFF6E9BFF),
    Color(0xFFFF8A7A),
    Color(0xFF5B8DEF),
  ];

  @override
  Widget build(BuildContext context) {
    // Same coin -> same color every time (stable hash of the symbol).
    final color =
        _palette[baseAsset.codeUnits.fold(0, (a, b) => a + b) %
            _palette.length];
    return ColoredBox(
      color: color.withValues(alpha: 0.14),
      child: Center(
        child: Text(
          baseAsset.isEmpty ? '?' : baseAsset[0],
          style: GoogleFonts.spaceGrotesk(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.42,
          ),
        ),
      ),
    );
  }
}
