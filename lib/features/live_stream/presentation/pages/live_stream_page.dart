import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/ad_service.dart';

class LiveStreamPage extends StatefulWidget {
  const LiveStreamPage({super.key});

  @override
  State<LiveStreamPage> createState() => _LiveStreamPageState();
}

class _LiveStreamPageState extends State<LiveStreamPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isFullscreen = false;
  final DateTime _openedAt = DateTime.now();
  bool _exitAdRequested = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _exitFullscreen();
    _tabController.dispose();
    super.dispose();
  }

  void _enterFullscreen() {
    setState(() => _isFullscreen = true);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _exitFullscreen() {
    if (!_isFullscreen) return;
    setState(() => _isFullscreen = false);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  Widget build(BuildContext context) {
    // Handle back button: exit fullscreen first, then navigate back
    return PopScope(
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _exitFullscreen();
          return;
        }
        if (_exitAdRequested ||
            DateTime.now().difference(_openedAt) <
                const Duration(seconds: 60)) {
          return;
        }
        _exitAdRequested = true;
        AdService.showInterstitial(reason: 'live_watch_complete');
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // Hide AppBar in fullscreen mode
        appBar: _isFullscreen
            ? null
            : AppBar(
                title: const Text('البث المباشر'),
                centerTitle: true,
                backgroundColor: Colors.white,
                elevation: 0,
                foregroundColor: AppColors.primary,
                bottom: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  tabs: const [
                    Tab(text: 'مكة المكرمة'),
                    Tab(text: 'المدينة المنورة'),
                  ],
                ),
              ),
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  // The WebView TabBarView
                  TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      LiveChannelView(
                        channelId: 'UCos52azQNBgW63_9uDJoPDA',
                        label: 'مكة المكرمة - قناة القرآن الكريم',
                      ),
                      LiveChannelView(
                        channelId: 'UCROKYPep-UuODNwyipe6JMw',
                        label: 'المدينة المنورة - قناة السنة النبوية',
                      ),
                    ],
                  ),

                  // Floating control buttons overlay
                  Positioned(
                    bottom: _isFullscreen ? 24 : 16,
                    right: 16,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Fullscreen toggle button
                        _buildControlButton(
                          icon: _isFullscreen
                              ? Icons.fullscreen_exit
                              : Icons.fullscreen,
                          onTap: _isFullscreen ? _exitFullscreen : _enterFullscreen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24, width: 0.5),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

/// A simple WebView that loads the YouTube channel's /live page directly.
/// No pre-fetching, no extra HTTP requests — fast and reliable.
class LiveChannelView extends StatefulWidget {
  final String channelId;
  final String label;

  const LiveChannelView({
    super.key,
    required this.channelId,
    required this.label,
  });

  @override
  State<LiveChannelView> createState() => _LiveChannelViewState();
}

class _LiveChannelViewState extends State<LiveChannelView>
    with AutomaticKeepAliveClientMixin {
  late final WebViewController _controller;
  bool _isLoading = true;
  OverlayEntry? _fullscreenOverlay;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/114.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            debugPrint('WebView error: ${error.description}');
          },
        ),
      )
      ..loadRequest(
        Uri.parse(
            'https://www.youtube.com/channel/${widget.channelId}/live'),
        headers: {'Referer': 'https://www.youtube.com/'},
      );

    // Also keep Android's native fullscreen support via WebChromeClient
    _setupAndroidFullscreen();
  }

  /// Handles YouTube's own fullscreen button (if the user taps it inside the player).
  void _setupAndroidFullscreen() {
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setCustomWidgetCallbacks(
        onShowCustomWidget:
            (Widget widget, OnHideCustomWidgetCallback callback) {
          SystemChrome.setPreferredOrientations([
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]);
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

          _fullscreenOverlay = OverlayEntry(
            builder: (_) => Material(
              color: Colors.black,
              child: SizedBox.expand(child: widget),
            ),
          );
          Overlay.of(context).insert(_fullscreenOverlay!);
        },
        onHideCustomWidget: () {
          _fullscreenOverlay?.remove();
          _fullscreenOverlay = null;
          SystemChrome.setPreferredOrientations(DeviceOrientation.values);
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        },
      );
    }
  }

  @override
  void dispose() {
    _fullscreenOverlay?.remove();
    _fullscreenOverlay = null;
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          SizedBox.expand(
            child: WebViewWidget(controller: _controller),
          ),
          if (_isLoading)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    widget.label,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
