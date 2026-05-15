import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../../core/theme/app_colors.dart';

class LiveStreamPage extends StatefulWidget {
  const LiveStreamPage({super.key});

  @override
  State<LiveStreamPage> createState() => _LiveStreamPageState();
}

class _LiveStreamPageState extends State<LiveStreamPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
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
      body: TabBarView(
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
    );
  }
}

/// A simple WebView that loads the YouTube channel's /live page directly.
/// No pre-fetching, no extra HTTP requests — fast and reliable.
/// Supports native Android fullscreen via WebChromeClient.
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
  bool get wantKeepAlive => true; // Keep WebView alive when switching tabs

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

    // Setup native fullscreen support on Android
    _setupAndroidFullscreen();
  }

  /// Hooks into Android's WebChromeClient to handle YouTube's native
  /// fullscreen button. When the user taps fullscreen:
  /// 1. An overlay covers the entire screen (including AppBar/TabBar)
  /// 2. Screen rotates to landscape
  /// 3. System bars are hidden (immersive mode)
  void _setupAndroidFullscreen() {
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setCustomWidgetCallbacks(
        onShowCustomWidget: (Widget widget, OnHideCustomWidgetCallback callback) {
          // Go landscape + immersive
          SystemChrome.setPreferredOrientations([
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]);
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

          // Show fullscreen overlay on top of everything
          _fullscreenOverlay = OverlayEntry(
            builder: (_) => Material(
              color: Colors.black,
              child: SizedBox.expand(child: widget),
            ),
          );
          Overlay.of(context).insert(_fullscreenOverlay!);
        },
        onHideCustomWidget: () {
          // Remove overlay and restore orientation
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
    // Clean up fullscreen state if active
    _fullscreenOverlay?.remove();
    _fullscreenOverlay = null;
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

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
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
