import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:http/http.dart' as http;
import '../../../../core/theme/app_colors.dart';

class LiveStreamPage extends StatefulWidget {
  const LiveStreamPage({super.key});

  @override
  State<LiveStreamPage> createState() => _LiveStreamPageState();
}

class _LiveStreamPageState extends State<LiveStreamPage> with SingleTickerProviderStateMixin {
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
          // Makkah - Al Quran Al Kareem channel
          YoutubeLivePlayer(
            channelId: 'UCos52azQNBgW63_9uDJoPDA',
            label: 'مكة المكرمة - قناة القرآن الكريم',
          ),
          // Madinah - Al Sunnah Al Nabawiyyah channel
          YoutubeLivePlayer(
            channelId: 'UCROKYPep-UuODNwyipe6JMw',
            label: 'المدينة المنورة - قناة السنة النبوية',
          ),
        ],
      ),
    );
  }
}

/// Fetches the current live video ID from a YouTube channel page.
/// When a channel has multiple simultaneous live streams, this picks the
/// primary one (the first one YouTube highlights on the /live page).
Future<String?> _fetchLiveVideoId(String channelId) async {
  try {
    // Request the channel's /live page which redirects to the active stream
    final response = await http.get(
      Uri.parse('https://www.youtube.com/channel/$channelId/live'),
      headers: {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/114.0.0.0 Mobile Safari/537.36',
        'Accept-Language': 'ar,en;q=0.9',
      },
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final body = response.body;

      // Strategy 1 (Best): Look for the canonical link which YouTube sets to the
      // primary/active live stream on the /live page redirect.
      // Example: <link rel="canonical" href="https://www.youtube.com/watch?v=XXXXXXXXXXX">
      final canonicalRegex = RegExp(r'<link\s+rel="canonical"\s+href="https://www\.youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})"');
      final canonicalMatch = canonicalRegex.firstMatch(body);
      if (canonicalMatch != null) {
        debugPrint('Found live video ID via canonical link: ${canonicalMatch.group(1)}');
        return canonicalMatch.group(1);
      }

      // Strategy 2: Look for videoId near an isLive marker.
      // YouTube's JSON data embeds "isLive":true near the active stream's videoId.
      final liveContextRegex = RegExp(r'"videoId":"([a-zA-Z0-9_-]{11})"[^}]*"isLive"\s*:\s*true');
      final liveMatch = liveContextRegex.firstMatch(body);
      if (liveMatch != null) {
        debugPrint('Found live video ID via isLive context: ${liveMatch.group(1)}');
        return liveMatch.group(1);
      }

      // Strategy 3: Look for the videoId in a live broadcast renderer block.
      // This handles the case where the /live page shows a list of streams.
      final rendererRegex = RegExp(r'"videoId"\s*:\s*"([a-zA-Z0-9_-]{11})".*?"style"\s*:\s*"LIVE"');
      final rendererMatch = rendererRegex.firstMatch(body);
      if (rendererMatch != null) {
        debugPrint('Found live video ID via renderer style: ${rendererMatch.group(1)}');
        return rendererMatch.group(1);
      }

      // Strategy 4 (Fallback): Take the first videoId found on the page.
      // Even with multiple streams, the /live page puts the primary one first.
      final videoIdRegex = RegExp(r'"videoId":"([a-zA-Z0-9_-]{11})"');
      final match = videoIdRegex.firstMatch(body);
      if (match != null) {
        debugPrint('Found live video ID via first videoId fallback: ${match.group(1)}');
        return match.group(1);
      }

      // Strategy 5 (Last resort): URL pattern
      final watchRegex = RegExp(r'/watch\?v=([a-zA-Z0-9_-]{11})');
      final watchMatch = watchRegex.firstMatch(body);
      if (watchMatch != null) {
        debugPrint('Found live video ID via watch URL fallback: ${watchMatch.group(1)}');
        return watchMatch.group(1);
      }
    }
  } catch (e) {
    debugPrint('Error fetching live video ID for $channelId: $e');
  }
  return null;
}

class YoutubeLivePlayer extends StatefulWidget {
  final String channelId;
  final String label;

  const YoutubeLivePlayer({
    super.key,
    required this.channelId,
    required this.label,
  });

  @override
  State<YoutubeLivePlayer> createState() => _YoutubeLivePlayerState();
}

class _YoutubeLivePlayerState extends State<YoutubeLivePlayer> {
  YoutubePlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLiveStream();
  }

  Future<void> _loadLiveStream() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    final videoId = await _fetchLiveVideoId(widget.channelId);

    if (!mounted) return;

    if (videoId != null) {
      // Dispose old controller if exists (on retry)
      _controller?.dispose();

      _controller = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          isLive: true,
          useHybridComposition: true,
          forceHD: false,
        ),
      );

      setState(() {
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'لا يوجد بث مباشر حالياً أو تعذر الاتصال';
      });
    }
  }

  @override
  void deactivate() {
    _controller?.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Loading state
    if (_isLoading) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'جاري تحميل البث المباشر...',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    // Error state
    if (_hasError || _controller == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.live_tv_rounded, size: 64, color: Colors.white24),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'تعذر تحميل البث',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _loadLiveStream,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Player state
    return Container(
      color: Colors.black,
      child: YoutubePlayerBuilder(
        onExitFullScreen: () {
          SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        },
        player: YoutubePlayer(
          controller: _controller!,
          showVideoProgressIndicator: true,
          liveUIColor: Colors.red,
          progressIndicatorColor: Colors.red,
          onReady: () {
            debugPrint('YouTube Player ready');
          },
          onEnded: (data) {
            // Reload to get new live stream if it ended
            _loadLiveStream();
          },
        ),
        builder: (context, player) => Column(
          children: [
            // The player takes up the main space
            Expanded(child: player),
            // Bottom info bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.black87,
              child: Row(
                children: [
                  // Live indicator
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, color: Colors.white, size: 8),
                        SizedBox(width: 4),
                        Text(
                          'مباشر',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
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
}
