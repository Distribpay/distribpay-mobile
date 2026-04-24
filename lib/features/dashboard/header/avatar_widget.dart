// lib/features/dashboard/header/avatar_widget.dart
import 'package:flutter/material.dart';

class AvatarWidget extends StatelessWidget {
  final double size;
  final double ringWidth;
  final ImageProvider? imageProvider;
  final String initials;
  final VoidCallback onTap;

  /// Permet de casser le cache quand user / photo change
  final String? cacheKey;

  const AvatarWidget({
    super.key,
    required this.size,
    required this.ringWidth,
    required this.onTap,
    required this.initials,
    this.imageProvider,
    this.cacheKey,
  });

  @override
  Widget build(BuildContext context) {
    final safeRingWidth = ringWidth < 0 ? 0.0 : ringWidth;
    final innerSize = (size - (safeRingWidth * 2)).clamp(0.0, size);

    Widget initialsFallback() {
      return Container(
        color: const Color(0xFF12141A),
        alignment: Alignment.center,
        child: Text(
          initials.trim().isEmpty ? 'U' : initials.trim().toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: innerSize * 0.34,
            letterSpacing: 0.35,
            height: 1.0,
          ),
        ),
      );
    }

    Widget avatarContent() {
      if (imageProvider == null) return initialsFallback();

      return Image(
        key: ValueKey(cacheKey ?? imageProvider.hashCode),
        image: imageProvider!,
        fit: BoxFit.cover,
        width: innerSize,
        height: innerSize,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return initialsFallback();
        },
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          if (frame == null) return initialsFallback();
          return AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: child,
          );
        },
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: size,
          width: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (safeRingWidth > 0)
                Container(
                  height: size,
                  width: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF5F9CFF),
                        Color(0xFF9B6BFF),
                      ],
                    ),
                  ),
                ),
              Container(
                height: innerSize,
                width: innerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF15171C),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: avatarContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
