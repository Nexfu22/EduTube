import 'dart:convert';
import 'package:http/http.dart' as http;
import 'secrets.dart';

enum YoutubeRegion { us, eg }

extension YoutubeRegionExt on YoutubeRegion {
  String get code => this == YoutubeRegion.us ? 'US' : 'EG';
  String get language => this == YoutubeRegion.us ? 'en' : 'ar';
  String get label => this == YoutubeRegion.us ? 'USA' : 'Egypt';
}

class YoutubeVideo {
  final String videoId;
  final String title;
  final String channelTitle;
  final String thumbnailUrl;
  final String channelId;
  final String publishedAt;
  final String duration;
  final String viewCount;
  final String likeCount;

  YoutubeVideo({
    required this.videoId,
    required this.title,
    required this.channelTitle,
    required this.thumbnailUrl,
    required this.channelId,
    required this.publishedAt,
    required this.duration,
    required this.viewCount,
    required this.likeCount,
  });
}

class YoutubePlaylist {
  final String playlistId;
  final String title;
  final String channelTitle;
  final String channelId;
  final String thumbnailUrl;
  final String publishedAt;
  final String itemCount;

  YoutubePlaylist({
    required this.playlistId,
    required this.title,
    required this.channelTitle,
    required this.channelId,
    required this.thumbnailUrl,
    required this.publishedAt,
    required this.itemCount,
  });
}

class YoutubeService {
  static const String _apiKey = youtubeApiKey;
  static const String _searchUrl = 'https://www.googleapis.com/youtube/v3/search';
  static const String _videosUrl = 'https://www.googleapis.com/youtube/v3/videos';
  static const String _playlistsUrl = 'https://www.googleapis.com/youtube/v3/playlists';

  Future<List<YoutubeVideo>> searchVideos(
    String query, {
    YoutubeRegion region = YoutubeRegion.eg,
  }) async {
    final searchUri = Uri.parse(_searchUrl).replace(queryParameters: {
      'part': 'snippet',
      'q': query,
      'type': 'video',
      'maxResults': '50',
      'regionCode': region.code,
      'relevanceLanguage': region.language,
      'safeSearch': 'strict',
      'key': _apiKey,
    });

    final searchResponse = await http.get(searchUri);
    if (searchResponse.statusCode != 200) {
      throw Exception('YouTube search error: ${searchResponse.statusCode} - ${searchResponse.body}');
    }

    final searchData = jsonDecode(searchResponse.body);
    final items = searchData['items'] as List;

    if (items.isEmpty) return [];

    final videoIds = items.map((item) => item['id']['videoId'] as String).join(',');
    final snippetById = {
      for (var item in items) item['id']['videoId']: item['snippet']
    };

    final videosUri = Uri.parse(_videosUrl).replace(queryParameters: {
      'part': 'statistics,contentDetails',
      'id': videoIds,
      'key': _apiKey,
    });

    final videosResponse = await http.get(videosUri);
    if (videosResponse.statusCode != 200) {
      throw Exception('YouTube videos error: ${videosResponse.statusCode} - ${videosResponse.body}');
    }

    final videosData = jsonDecode(videosResponse.body);
    final videoItems = videosData['items'] as List;

    return videoItems.map((item) {
      final id = item['id'];
      final snippet = snippetById[id];
      final statistics = item['statistics'];
      final contentDetails = item['contentDetails'];

      return YoutubeVideo(
        videoId: id,
        title: snippet['title'],
        channelTitle: snippet['channelTitle'],
        channelId: snippet['channelId'],
        thumbnailUrl: snippet['thumbnails']['medium']['url'],
        publishedAt: snippet['publishedAt'],
        duration: contentDetails['duration'],
        viewCount: statistics['viewCount'] ?? '0',
        likeCount: statistics['likeCount'] ?? '0',
      );
    }).toList();
  }

  Future<List<YoutubePlaylist>> searchPlaylists(
    String query, {
    YoutubeRegion region = YoutubeRegion.eg,
  }) async {
    final searchUri = Uri.parse(_searchUrl).replace(queryParameters: {
      'part': 'snippet',
      'q': query,
      'type': 'playlist',
      'maxResults': '50',
      'regionCode': region.code,
      'relevanceLanguage': region.language,
      'safeSearch': 'strict',
      'key': _apiKey,
    });

    final searchResponse = await http.get(searchUri);
    if (searchResponse.statusCode != 200) {
      throw Exception('YouTube playlist search error: ${searchResponse.statusCode} - ${searchResponse.body}');
    }

    final searchData = jsonDecode(searchResponse.body);
    final items = searchData['items'] as List;

    if (items.isEmpty) return [];

    final playlistIds = items.map((item) => item['id']['playlistId'] as String).join(',');
    final snippetById = {
      for (var item in items) item['id']['playlistId']: item['snippet']
    };

    // Fetch itemCount for each playlist
    final playlistsUri = Uri.parse(_playlistsUrl).replace(queryParameters: {
      'part': 'contentDetails',
      'id': playlistIds,
      'key': _apiKey,
    });

    final playlistsResponse = await http.get(playlistsUri);
    if (playlistsResponse.statusCode != 200) {
      throw Exception('YouTube playlists error: ${playlistsResponse.statusCode} - ${playlistsResponse.body}');
    }

    final playlistsData = jsonDecode(playlistsResponse.body);
    final playlistItems = playlistsData['items'] as List;
    final itemCountById = {
      for (var item in playlistItems)
        item['id']: (item['contentDetails']?['itemCount'] ?? 0).toString()
    };

    return items.map((item) {
      final id = item['id']['playlistId'] as String;
      final snippet = snippetById[id];

      return YoutubePlaylist(
        playlistId: id,
        title: snippet['title'],
        channelTitle: snippet['channelTitle'],
        channelId: snippet['channelId'],
        thumbnailUrl: snippet['thumbnails']['medium']['url'],
        publishedAt: snippet['publishedAt'],
        itemCount: itemCountById[id] ?? '0',
      );
    }).toList();
  }
}
