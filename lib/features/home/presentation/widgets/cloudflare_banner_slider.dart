import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/slider_provider.dart';

class CloudflareBannerSlider extends StatefulWidget {
  final List<SliderItem> items;
  final double height;

  const CloudflareBannerSlider({
    super.key,
    required this.items,
    this.height = 140.0,
  });

  @override
  State<CloudflareBannerSlider> createState() => _CloudflareBannerSliderState();
}

class _CloudflareBannerSliderState extends State<CloudflareBannerSlider> {
  late final PageController _pageController;
  Timer? _autoPlayTimer;
  Timer? _interactionTimer;
  bool _isUserInteracting = false;
  
  // Large multiple to support virtually infinite looping
  static const int _infiniteOffsetMultiplier = 1000;
  late final int _initialPage;

  @override
  void initState() {
    super.initState();
    // Start at a multiple of items count in the middle of our infinite scroll range
    _initialPage = widget.items.isEmpty ? 0 : widget.items.length * (_infiniteOffsetMultiplier ~/ 2);
    _pageController = PageController(initialPage: _initialPage);
    
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _stopAutoPlay();
    if (widget.items.length <= 1) return;

    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_pageController.hasClients && !_isUserInteracting && mounted) {
        final int currentPage = _pageController.page!.round();
        
        // Since the app is in Arabic (RTL) only, incrementing the index (+ 1)
        // automatically slides pages from left to right.
        _pageController.animateToPage(
          currentPage + 1,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _stopAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
  }

  void _handleUserInteractionStart() {
    if (!_isUserInteracting) {
      _isUserInteracting = true;
      _stopAutoPlay();
    }
    _interactionTimer?.cancel();
  }

  void _handleUserInteractionEnd() {
    _interactionTimer?.cancel();
    // Restart autoplay after 4 seconds of idle time
    _interactionTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        _isUserInteracting = false;
        _startAutoPlay();
      }
    });
  }

  @override
  void dispose() {
    _stopAutoPlay();
    _interactionTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleSliderTap(SliderItem item) async {
    // Provide a light tactile feedback on tap
    HapticFeedback.lightImpact();

    if (item.linkType == 'external') {
      final uri = Uri.parse(item.link);
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        debugPrint('CloudflareBannerSlider: Failed to launch external link: ${item.link}. Error: $e');
      }
    } else if (item.linkType == 'internal') {
      if (item.link.isNotEmpty) {
        try {
          context.push(item.link);
        } catch (e) {
          debugPrint('CloudflareBannerSlider: Failed to navigate to internal link: ${item.link}. Error: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollStartNotification) {
          _handleUserInteractionStart();
        } else if (notification is ScrollEndNotification) {
          _handleUserInteractionEnd();
        }
        return false;
      },
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF1E5631).withValues(alpha: 0.12), // Subtle primary color border
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: PageView.builder(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          itemBuilder: (context, index) {
            final itemIndex = index % widget.items.length;
            final item = widget.items[itemIndex];

            return Stack(
              fit: StackFit.expand,
              children: [
                // Network Image with Cache
                CachedNetworkImage(
                  imageUrl: item.imageUrl,
                  fit: BoxFit.cover,
                  httpHeaders: const {
                    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
                  },
                  placeholder: (context, url) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF1E5631).withValues(alpha: 0.05),
                          const Color(0xFF1E5631).withValues(alpha: 0.15),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          const Color(0xFF1E5631).withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => _buildFallbackBanner(),
                ),
                
                // Glassmorphic Gradient Overlay for premium style
                IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.05),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.25),
                        ],
                      ),
                    ),
                  ),
                ),

                // Promotional material is labelled as an ad, never
                // presented as publisher content.
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFC107),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'إعلان · Ad',
                      style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // 100% Reliable InkWell touch overlay
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleSliderTap(item),
                      splashColor: Colors.white.withValues(alpha: 0.15),
                      highlightColor: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ).animate().fade(duration: 500.ms).scale(begin: const Offset(0.96, 0.96));
  }

  // Premium fallback widget if image loading fails
  Widget _buildFallbackBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E5631).withValues(alpha: 0.85),
            const Color(0xFF133b21),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Islamic geometric background decoration
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.star_outline,
              size: 150,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Positioned(
            left: 20,
            top: 20,
            child: Icon(
              Icons.mosque,
              size: 40,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.explore_outlined,
                  color: Colors.white70,
                  size: 28,
                ).animate(onPlay: (controller) => controller.repeat())
                 .shimmer(delay: 2000.ms, duration: 1500.ms),
                const SizedBox(height: 8),
                const Text(
                  'نسك الحج والعمرة',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    fontFamily: 'Almarai',
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
