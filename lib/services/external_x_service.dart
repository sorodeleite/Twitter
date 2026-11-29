import 'dart:convert';
import 'dart:io';

import '../models.dart';

class ExternalXSource {
  const ExternalXSource({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarEmoji,
  });

  final String id;
  final String name;
  final String handle;
  final String avatarEmoji;

  Account toAccount() => Account(
        id: id,
        name: name,
        handle: '@$handle',
        bio: 'Atualizações públicas importadas do X.',
        website: 'https://x.com/$handle',
        avatarEmoji: avatarEmoji,
        autoInteract: false,
        isBot: false,
        isFriend: false,
      );
}

class ExternalXService {
  static const sources = <ExternalXSource>[
    ExternalXSource(
      id: 'external-acervyillit',
      name: 'Acervo ILLIT',
      handle: 'acervyillit',
      avatarEmoji: '📸',
    ),
    ExternalXSource(
      id: 'external-ILLITHQBR',
      name: 'ILLIT HQ BR',
      handle: 'ILLITHQBR',
      avatarEmoji: '📰',
    ),
    ExternalXSource(
      id: 'external-heartipink',
      name: 'heartipink',
      handle: 'heartipink',
      avatarEmoji: '🎀',
    ),
    ExternalXSource(
      id: 'external-bomigvee',
      name: 'Bomigvee',
      handle: 'Bomigvee',
      avatarEmoji: '🩷',
    ),
    ExternalXSource(
      id: 'external-9irlly',
      name: '9irlly',
      handle: '9irlly',
      avatarEmoji: '🪽',
    ),
    ExternalXSource(
      id: 'external-rilakkuma_gyr',
      name: 'rilakkuma_gyr',
      handle: 'rilakkuma_gyr',
      avatarEmoji: '🧸',
    ),
    ExternalXSource(
      id: 'external-kikilala_sanrio',
      name: 'kikilala_sanrio',
      handle: 'kikilala_sanrio',
      avatarEmoji: '🌟',
    ),
    ExternalXSource(
      id: 'external-wishmemell',
      name: 'Wishmemell',
      handle: 'Wishmemell',
      avatarEmoji: '☁️',
    ),
    ExternalXSource(
      id: 'external-sanrio_news',
      name: 'sanrio_news',
      handle: 'sanrio_news',
      avatarEmoji: '🎀',
    ),
    ExternalXSource(
      id: 'external-jinbesan_sanx',
      name: 'jinbesan_sanx',
      handle: 'jinbesan_sanx',
      avatarEmoji: '🐬',
    ),
    ExternalXSource(
      id: 'external-sanx_netshop',
      name: 'sanx_netshop',
      handle: 'sanx_netshop',
      avatarEmoji: '🛍️',
    ),
    ExternalXSource(
      id: 'external-elit_quprids',
      name: 'elit_quprids',
      handle: 'elit_quprids',
      avatarEmoji: '💗',
    ),
    ExternalXSource(
      id: 'external-rongnee',
      name: 'rongnee',
      handle: 'rongnee',
      avatarEmoji: '🌷',
    ),
  ];

  static Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124 Mobile Safari/537.36',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/rss+xml, application/xml, text/xml, */*');
      final response = await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) return null;
      return await utf8.decodeStream(response);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static String _decode(String value) {
    var text = value.replaceAll(RegExp(r'<!\[CDATA\[|\]\]>'), '');
    text = text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '');
      return code == null ? '' : String.fromCharCode(code);
    });
    text = text.replaceAllMapped(RegExp(r'&#x([0-9a-f]+);', caseSensitive: false), (m) {
      final code = int.tryParse(m.group(1) ?? '', radix: 16);
      return code == null ? '' : String.fromCharCode(code);
    });
    return text;
  }

  static String _plainText(String value) {
    final decoded = _decode(value)
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), ' ');
    return decoded
        .replaceAll(RegExp(r'\bmedia\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s*\n\s*\n+'), '\n\n')
        .trim();
  }

  static String? _tag(String block, String tag) {
    final match = RegExp(
      '<$tag(?:\\s[^>]*)?>([\\s\\S]*?)</$tag>',
      caseSensitive: false,
    ).firstMatch(block);
    return match?.group(1);
  }

  static String? _attribute(String block, String tag, String attribute) {
    final element = RegExp('<$tag\\b[^>]*>', caseSensitive: false).firstMatch(block)?.group(0);
    if (element == null) return null;
    return RegExp("$attribute=[\"']([^\"']+)[\"']", caseSensitive: false)
        .firstMatch(element)
        ?.group(1);
  }

  static int _date(String? value) {
    if (value == null) return DateTime.now().millisecondsSinceEpoch;
    final parsed = DateTime.tryParse(value) ?? (() {
      try {
        return HttpDate.parse(value);
      } catch (_) {
        return null;
      }
    })();
    return parsed?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;
  }

  static String _id(String sourceId, String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return '$sourceId-$hash';
  }


  static int? _number(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static Future<Map<String, dynamic>?> _fetchStatus(String id) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(
        Uri.parse('https://api.fxtwitter.com/2/status/$id'),
      );
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124 Mobile Safari/537.36',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 14));
      if (response.statusCode != HttpStatus.ok) return null;
      final decoded = jsonDecode(await utf8.decodeStream(response));
      if (decoded is! Map<String, dynamic> || decoded['code'] != 200) return null;
      final status = decoded['status'];
      return status is Map<String, dynamic> ? status : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Post? _quotedPostFromStatus(Map<String, dynamic> status) {
    final author = status['author'] is Map
        ? Map<String, dynamic>.from(status['author'] as Map)
        : <String, dynamic>{};
    final media = status['media'] is Map
        ? Map<String, dynamic>.from(status['media'] as Map)
        : <String, dynamic>{};

    final photos = media['photos'];
    final imageUrls = photos is List
        ? photos.whereType<Map>()
            .map((photo) => photo['url'])
            .whereType<String>()
            .where((url) => url.startsWith('http'))
            .take(20)
            .toList()
        : <String>[];
    final imageUrl = imageUrls.isNotEmpty ? imageUrls.first : null;

    String? videoUrl;
    String? thumbnailUrl;
    final videos = media['videos'];
    if (videos is List && videos.isNotEmpty && videos.first is Map) {
      final video = videos.first as Map;
      final formats = video['formats'];
      if (formats is List) {
        final mp4 = formats.whereType<Map>().where(
          (format) => format['container'] == 'mp4' && format['url'] is String,
        ).toList()
          ..sort((a, b) => (_number(b['bitrate']) ?? 0).compareTo(_number(a['bitrate']) ?? 0));
        if (mp4.isNotEmpty) videoUrl = mp4.first['url'] as String;
      }
      final fallback = video['url'];
      if (videoUrl == null && fallback is String && fallback.startsWith('http')) {
        videoUrl = fallback;
      }
      final thumb = video['thumbnail_url'];
      if (thumb is String && thumb.startsWith('http')) thumbnailUrl = thumb;
    }

    final timestamp = _number(status['created_timestamp']);
    final verification = author['verification'];
    final verified = verification is Map && verification['verified'] == true;
    final screenName = (author['screen_name'] ?? 'indisponivel').toString();
    final statusId = (status['id'] ?? '').toString();
    final tombstone = status['type'] == 'tombstone';

    return Post(
      id: 'quoted-$statusId',
      accountId: 'quoted-$screenName',
      name: (author['name'] ?? (tombstone ? 'Publicação indisponível' : 'Conta')).toString(),
      handle: '@$screenName',
      avatarEmoji: '♡',
      avatarPath: author['avatar_url'] is String
          ? author['avatar_url'] as String
          : null,
      text: (status['text'] ?? status['message'] ?? 'Esta publicação não está disponível.').toString(),
      createdAtMs: timestamp == null
          ? DateTime.now().millisecondsSinceEpoch
          : timestamp * 1000,
      verified: verified,
      imageUrl: imageUrl,
      imageUrls: imageUrls,
      videoUrl: videoUrl,
      videoThumbnailUrl: thumbnailUrl,
      linkUrl: status['url'] is String ? status['url'] as String : null,
      likes: _number(status['likes']) ?? 0,
      reposts: _number(status['reposts']) ?? 0,
      views: _number(status['views']) ?? 0,
      isBot: false,
    );
  }

  static Future<void> _enrichPost(Post post) async {
    final match = RegExp(r'/status/(\d+)').firstMatch(post.linkUrl ?? '');
    final id = match?.group(1);
    if (id == null) return;
    final status = await _fetchStatus(id);
    if (status == null) return;

    final quote = status['quote'];
    if (quote is Map) {
      post.quotedPost = _quotedPostFromStatus(Map<String, dynamic>.from(quote));
    }

    final likes = _number(status['likes']);
    final reposts = _number(status['reposts']);
    final replies = _number(status['replies']);
    final views = _number(status['views']);
    if (likes != null) post.likes = likes;
    if (reposts != null) post.reposts = reposts;
    if (views != null) post.views = views;
    if (replies != null) post.externalRepliesCount = replies;
    post.externalRepliesAvailable = replies != null;
    post.externalViewsAvailable = views != null;
    post.externalMetricsAvailable =
        likes != null || reposts != null || replies != null || views != null;

    final media = status['media'];
    if (media is! Map<String, dynamic>) return;
    final photos = media['photos'];
    if (photos is List) {
      final imageUrls = photos.whereType<Map>()
          .map((photo) => photo['url'])
          .whereType<String>()
          .where((url) => url.startsWith('http'))
          .take(20)
          .toList();
      post.imageUrls = imageUrls;
      post.imageUrl = imageUrls.isNotEmpty ? imageUrls.first : null;
    }

    final videos = media['videos'];
    if (videos is List && videos.isNotEmpty && videos.first is Map) {
      final video = videos.first as Map;
      final formats = video['formats'];
      String? mp4Url;
      if (formats is List) {
        final mp4Formats = formats.whereType<Map>().where(
          (format) => format['container'] == 'mp4' && format['url'] is String,
        ).toList()
          ..sort((a, b) => (_number(b['bitrate']) ?? 0).compareTo(_number(a['bitrate']) ?? 0));
        if (mp4Formats.isNotEmpty) mp4Url = mp4Formats.first['url'] as String;
      }
      final fallbackUrl = video['url'];
      if (mp4Url == null && fallbackUrl is String && fallbackUrl.toLowerCase().contains('.mp4')) {
        mp4Url = fallbackUrl;
      }
      if (mp4Url != null) post.videoUrl = mp4Url;
      final thumbnail = video['thumbnail_url'];
      if (thumbnail is String && thumbnail.startsWith('http')) {
        post.videoThumbnailUrl = thumbnail;
      }
    }
  }

  static Future<List<Post>> fetch(ExternalXSource source) async {
    final url = 'https://fxtwitter.com/${source.handle}/feed.xml?count=25&safe=1';
    final xml = await _get(url);
    if (xml == null || xml.isEmpty) return [];
    final items = RegExp(r'<item\b[^>]*>([\s\S]*?)</item>', caseSensitive: false)
        .allMatches(xml);
    final posts = <Post>[];
    for (final match in items) {
      final item = match.group(1) ?? '';
      final link = _decode(_tag(item, 'link') ?? '').trim();
      final guid = _decode(_tag(item, 'guid') ?? '').trim();
      final description = _plainText(
        _tag(item, 'description') ?? _tag(item, 'content:encoded') ?? '',
      );
      final title = _plainText(_tag(item, 'title') ?? '');
      final text = description.isNotEmpty ? description : title;
      if (text.isEmpty) continue;

      final enclosure = _attribute(item, 'enclosure', 'url');
      final mediaContent = _attribute(item, 'media:content', 'url');
      final mediaThumbnail = _attribute(item, 'media:thumbnail', 'url');
      final mediaCandidates = [enclosure, mediaContent, mediaThumbnail].whereType<String>();
      final videoCandidate = mediaCandidates.firstWhere(
        (candidate) {
          final lower = candidate.toLowerCase();
          return lower.contains('.mp4') || lower.contains('/vid/');
        },
        orElse: () => '',
      );
      final imageCandidate = mediaCandidates.firstWhere(
        (candidate) {
          final lower = candidate.toLowerCase();
          return !lower.contains('.mp4') && !lower.contains('/vid/') && !lower.contains('video');
        },
        orElse: () => '',
      );
      final imageUrl = imageCandidate.isEmpty ? null : imageCandidate;
      final videoUrl = videoCandidate.isEmpty ? null : videoCandidate;
      final permalink = link.startsWith('http')
          ? link
          : (guid.startsWith('http') ? guid : 'https://x.com/${source.handle}');
      final seed = guid.isNotEmpty ? guid : (link.isNotEmpty ? link : '$text-${_tag(item, 'pubDate')}');
      posts.add(Post(
        id: _id(source.id, seed),
        accountId: source.id,
        name: source.name,
        handle: '@${source.handle}',
        avatarEmoji: source.avatarEmoji,
        text: text,
        createdAtMs: _date(_tag(item, 'pubDate')),
        imageUrl: imageUrl,
        videoUrl: videoUrl,
        videoThumbnailUrl: mediaThumbnail,
        linkUrl: permalink,
        linkTitle: 'Ver publicação no X',
        isBot: false,
      ));
    }
    for (var i = 0; i < posts.length && i < 10; i += 5) {
      final batch = posts.skip(i).take(5);
      await Future.wait(batch.map(_enrichPost));
    }
    return posts;
  }

  static Future<List<Post>> fetchAll() async {
    final results = await Future.wait(sources.map(fetch));
    return results.expand((items) => items).toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
  }
}
