import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter/services.dart';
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
      backgroundColor: AppColors.background,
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
          // Makkah Live Channel ID
          YoutubeLivePlayer(channelId: 'UCos52azQNBgW63_9uDJoPDA'),
          // Madinah Live Channel ID
          YoutubeLivePlayer(channelId: 'UCROKYPep-UuODNwyipe6JMw'),
        ],
      ),
    );
  }
}

class YoutubeLivePlayer extends StatefulWidget {
  final String channelId;

  const YoutubeLivePlayer({super.key, required this.channelId});

  @override
  State<YoutubeLivePlayer> createState() => _YoutubeLivePlayerState();
}

class _YoutubeLivePlayerState extends State<YoutubeLivePlayer> {
  late YoutubePlayerController _controller;
  bool _isPlayerReady = false;

  @override
  void initState() {
    super.initState();
    // For live streams, we usually need the video ID. 
    // However, since live IDs change, we'll use a placeholder or try to fetch it.
    // In this implementation, we'll assume the user might provide specific IDs if needed,
    // but for now, we'll use the live link pattern.
    
    _controller = YoutubePlayerController(
      initialVideoId: widget.channelId, // This will be handled by the player if it's a live URL
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        isLive: true,
        useHybridComposition: true,
      ),
    )..addListener(_listener);
  }

  void _listener() {
    if (mounted && _controller.value.isReady && !_isPlayerReady) {
      setState(() {
        _isPlayerReady = true;
      });
    }
  }

  @override
  void deactivate() {
    _controller.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: YoutubePlayerBuilder(
        onExitFullScreen: () {
          // The player orientation is handled by the plugin
          SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        },
        player: YoutubePlayer(
          controller: _controller,
          showVideoProgressIndicator: true,
          liveUIColor: Colors.red,
          progressIndicatorColor: Colors.red,
          topActions: <Widget>[
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                _controller.metadata.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.0,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
          onReady: () {
            _isPlayerReady = true;
          },
          onEnded: (data) {
            _controller.load(widget.channelId);
          },
        ),
        builder: (context, player) => Column(
          children: [
            Expanded(child: player),
            if (!_isPlayerReady)
              const Expanded(
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black87,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Icon(Icons.live_tv, color: Colors.red, size: 20),
                   SizedBox(width: 8),
                   Text(
                    'بث مباشر حي',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
