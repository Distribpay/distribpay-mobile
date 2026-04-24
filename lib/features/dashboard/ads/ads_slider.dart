import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

class AdsSlider extends StatefulWidget {
  final List<String> imagePaths;

  final double height;
  final bool autoPlay;
  final Duration autoPlayInterval;
  final Duration slideDuration;

  const AdsSlider({
    super.key,
    required this.imagePaths,
    this.height = 112,
    this.autoPlay = true,
    this.autoPlayInterval = const Duration(seconds: 15),
    this.slideDuration = const Duration(milliseconds: 800),
  });

  @override
  State<AdsSlider> createState() => _AdsSliderState();
}

class _AdsSliderState extends State<AdsSlider> {
  late PageController _pc;

  Timer? _timer;
  bool _userTouching = false;
  int _activeDot = 0;

  int get _n => widget.imagePaths.length;
  int get _initialPage => (_n <= 1) ? 0 : _n * 1000;

  @override
  void initState() {
    super.initState();
    _pc = PageController(initialPage: _initialPage);
    _activeDot = (_n <= 1) ? 0 : _initialPage % _n;

    if (widget.autoPlay) {
      _startAutoPlay();
    }
  }

  void _restartControllerIfNeeded() {
    final oldController = _pc;
    _pc = PageController(initialPage: _initialPage);
    _activeDot = 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldController.dispose();
    });
  }

  void _startAutoPlay() {
    if (_n <= 1) return;

    _timer?.cancel();

    _timer = Timer.periodic(widget.autoPlayInterval, (_) {
      if (!mounted) return;
      if (!_pc.hasClients) return;
      if (_userTouching) return;

      final current = _pc.page?.round() ?? _pc.initialPage;
      final next = current + 1;

      _pc.animateToPage(
        next,
        duration: widget.slideDuration,
        curve: Curves.easeInOut,
      );
    });
  }

  void _pauseAutoPlay() {
    if (_n <= 1) return;

    _userTouching = true;
    _timer?.cancel();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      _userTouching = false;
      if (widget.autoPlay) {
        _startAutoPlay();
      }
    });
  }

  @override
  void didUpdateWidget(covariant AdsSlider oldWidget) {
    super.didUpdateWidget(oldWidget);

    final listChanged =
        oldWidget.imagePaths.length != widget.imagePaths.length ||
            !_sameList(oldWidget.imagePaths, widget.imagePaths);

    if (listChanged) {
      _timer?.cancel();
      _restartControllerIfNeeded();
      if (widget.autoPlay) {
        _startAutoPlay();
      }
      return;
    }

    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.autoPlayInterval != widget.autoPlayInterval ||
        oldWidget.slideDuration != widget.slideDuration) {
      _timer?.cancel();
      if (widget.autoPlay) {
        _startAutoPlay();
      }
    }
  }

  bool _sameList(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;

    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_n == 0) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (_) => _pauseAutoPlay(),
          onPointerMove: (_) => _pauseAutoPlay(),
          child: _PremiumAdsCard(
            height: widget.height,
            child: PageView.builder(
              controller: _pc,
              clipBehavior: Clip.hardEdge,
              physics: const PageScrollPhysics(),
              onPageChanged: (pageIndex) {
                if (_n <= 1) return;
                setState(() => _activeDot = pageIndex % _n);
              },
              itemBuilder: (_, pageIndex) {
                final realIndex = pageIndex % _n;
                return _AdSlide(imagePath: widget.imagePaths[realIndex]);
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_n > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_n, (i) {
              final active = i == _activeDot;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 6,
                width: active ? 16 : 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: active
                      ? Colors.white.withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.25),
                ),
              );
            }),
          ),
      ],
    );
  }
}

class _AdSlide extends StatelessWidget {
  final String imagePath;

  const _AdSlide({required this.imagePath});

  bool get _isNetworkImage {
    final value = imagePath.trim().toLowerCase();
    return value.startsWith('http://') || value.startsWith('https://');
  }

  bool get _isFileImage {
    final value = imagePath.trim().toLowerCase();
    return value.startsWith('file://');
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: _buildImage(),
    );
  }

  Widget _buildImage() {
    final path = imagePath.trim();

    if (path.isEmpty) {
      return _fallback();
    }

    if (_isNetworkImage) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _fallback(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _loading();
        },
      );
    }

    if (_isFileImage) {
      final normalizedPath = Uri.parse(path).toFilePath();

      return Image.file(
        File(normalizedPath),
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    return Image.asset(
      path,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _loading() {
    return Container(
      color: const Color(0xFF131417),
      alignment: Alignment.center,
      child: const SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      color: const Color(0xFF131417),
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_rounded,
        size: 28,
        color: Colors.white.withValues(alpha: 0.55),
      ),
    );
  }
}

class _PremiumAdsCard extends StatelessWidget {
  final double height;
  final Widget child;

  const _PremiumAdsCard({
    required this.height,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const radius = 20.0;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: child),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.12),
                      const Color(0xFF4DA3FF).withValues(alpha: 0.07),
                      const Color(0xFF9B6BFF).withValues(alpha: 0.06),
                      Colors.black.withValues(alpha: 0.18),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.28),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
