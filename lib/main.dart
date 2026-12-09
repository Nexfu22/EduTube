import 'package:flutter/material.dart';
import 'gemini_service.dart';
import 'youtube_service.dart';
import 'format_utils.dart';
import 'video_player_screen.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/services.dart';




Future<void> _openInYtdlnis(BuildContext context, YoutubeVideo video) async {
  final url = 'https://youtu.be/${video.videoId}';

  final intent = AndroidIntent(
    action: 'android.intent.action.SEND',
    package: 'com.deniscerri.ytdl',
    type: 'text/plain',
    arguments: <String, dynamic>{
      'android.intent.extra.TEXT': url,
    },
    flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
  );

  try {
    await intent.launch();
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('YTDLnis isn\'t installed on this device.')),
      );
    }
  }
}


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Edu YouTube',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      themeMode: ThemeMode.dark, // forces dark mode always, ignores system setting
      home: const SearchScreen(),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GeminiService _geminiService = GeminiService();
  final YoutubeService _youtubeService = YoutubeService();

  bool _isLoading = false;
  String? _statusMessage;
  List<YoutubeVideo> _results = [];

  void _onSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _statusMessage = null;
      _results = [];
    });

    final isEdu = await _geminiService.isEducational(query);

    if (!isEdu) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Not educational ❌ — search blocked.';
      });
      return;
    }

    try {
      final results = await _youtubeService.searchVideos(query);
      setState(() {
        _isLoading = false;
        _results = results;
        _statusMessage = results.isEmpty ? 'No results found.' : null;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Error fetching results: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edu YouTube')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: 'Search educational content...',
                counterStyle: const TextStyle(color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _onSearch),
              ),
              onSubmitted: (_) => _onSearch(),
            ),
            const SizedBox(height: 20),
            if (_isLoading) const CircularProgressIndicator(),
            if (_statusMessage != null) Text(_statusMessage!),
            if (_results.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
  final video = _results[index];
  return InkWell(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PersonalYoutubePlayer(
            youtubeUrl: video.videoId,
          ),
        ),
      );
    },
    child: Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Full-width thumbnail with duration badge
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  video.thumbnailUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                bottom: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  color: Colors.black87,
                  child: Text(
                    formatDuration(video.duration),
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Metadata row: avatar + title/subtitle + share icon
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.grey,
                  child: Icon(Icons.person, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        video.channelTitle,
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      Text(
                        '${formatCount(video.viewCount)} views • ${formatCount(video.likeCount)} likes • ${formatDate(video.publishedAt)}',
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                 IconButton(
      icon: const Icon(Icons.download_outlined, size: 20),
      onPressed: () => _openInYtdlnis(context, video),
    ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
},



                ),
              ),
          ],
        ),
      ),
    );
  }
}


