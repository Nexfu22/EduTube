import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class PersonalYoutubePlayer extends StatefulWidget {
  final String youtubeUrl;
  
  // Accept the dynamic video URL from the thumbnail selection screen
  const PersonalYoutubePlayer({super.key, required this.youtubeUrl});

  @override
  State<PersonalYoutubePlayer> createState() => _PersonalYoutubePlayerState();
}

class _PersonalYoutubePlayerState extends State<PersonalYoutubePlayer> {
  late YoutubeExplode _ytExplode;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isLoading = true;
  String _errorMessage = '';
  StreamManifest? _cachedManifest;

  @override
  void initState() {
    super.initState();
    _ytExplode = YoutubeExplode();
    // Force immersive fullscreen mode immediately when page pushes
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // 1. Fetch manifest from YouTube
      _cachedManifest ??= await _ytExplode.videos.streams.getManifest(widget.youtubeUrl);
      
      // 2. Select the single combined video+audio file with the highest quality natively
      final muxedStreams = _cachedManifest!.muxed.toList();
      if (muxedStreams.isEmpty) {
        throw Exception("No playable video streams available.");
      }
      
      muxedStreams.sort((a, b) => a.videoQuality.index.compareTo(b.videoQuality.index));
      final bestMuxedStream = muxedStreams.last;

      // 3. Clean up older players to prevent overlapping background audio memory leaks
      if (_videoController != null) {
        await _videoController!.dispose();
        _chewieController?.dispose();
        _videoController = null;
        _chewieController = null;
      }

      // 4. Initialize native system stream player using the chosen feed URL
      _videoController = VideoPlayerController.networkUrl(bestMuxedStream.url);
      await _videoController!.initialize();

      // 5. Build full screen configuration without additional option sheets
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        fullScreenByDefault: true,
        deviceOrientationsOnEnterFullScreen: [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
        showControls: true,
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Text(errorMessage, style: const TextStyle(color: Colors.white)),
          );
        },
      );

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Playback Error: $e';
      });
    }
  }

  @override
  void dispose() {
    // Revert phone back to standard layout portrait rules when leaving the player
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _ytExplode.close();
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.red))
                : _errorMessage.isNotEmpty
                    ? Center(child: Text(_errorMessage, style: const TextStyle(color: Colors.white)))
                    : Center(child: Chewie(controller: _chewieController!)),
          ),
          
          // Floating overlay escape button back to thumbnail gallery
          Positioned(
            top: 24,
            left: 24,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
