import 'dart:convert';
import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';
import '../models/models.dart';

/// Anti-bloat LRU disk cache for book covers (default max 100 MB, 1200 thumbnails).
class CoverCacheManager {
  CoverCacheManager({this.maxObjects = 1200, this.staleDays = 60})
      : _cacheKey = 'my_lib_cover_cache' {
    instance = CacheManager(
      Config(
        _cacheKey,
        stalePeriod: Duration(days: staleDays),
        maxNrOfCacheObjects: maxObjects,
      ),
    );
  }

  final String _cacheKey;
  final int maxObjects;
  final int staleDays;
  int maxCacheMb = AppConfig.defaultCacheMaxMb;
  late CacheManager instance;

  Future<double> estimateCacheSizeMb() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = Directory(p.join(tempDir.path, _cacheKey));
      if (!await cacheDir.exists()) return 0.0;
      var bytes = 0;
      await for (final entity in cacheDir.list(recursive: true)) {
        if (entity is File) {
          bytes += await entity.length();
        }
      }
      return bytes / (1024 * 1024);
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> clearCache() async {
    await instance.emptyCache();
  }
}

/// Direct client metadata & price lookup chain:
/// 1. Google Books API
/// 2. Open Library API (fallback)
/// 3. AniList GraphQL API (for comic/manga/light_novel or title lookup)
/// 4. Gramedia `/ai/search?q=<resolved_title>` (NEVER searches Gramedia by ISBN directly!)
class BookLookupService {
  BookLookupService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 8);

  Future<List<BookLookupResult>> lookupByIsbn(
    String rawIsbn, {
    ItemCategory categoryHint = ItemCategory.book,
  }) async {
    final isbn = rawIsbn.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (isbn.isEmpty) return const [];

    BookLookupResult? primary = await _fetchGoogleBooks('isbn:$isbn');
    primary ??= await _fetchOpenLibraryByIsbn(isbn);

    if (primary == null && categoryHint.isComicLike) {
      primary = await _fetchAniList(isbn);
    }

    if (primary == null) {
      return const [];
    }

    // Attach Indonesian price/stock/cover from Gramedia using the resolved title.
    final enriched = await _enrichWithGramedia(primary);
    return [enriched];
  }

  Future<List<BookLookupResult>> searchByTitle(
    String query, {
    ItemCategory categoryHint = ItemCategory.book,
  }) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];

    final results = <BookLookupResult>[];

    // If user pasted an ISBN inside the search box, switch to ISBN flow.
    final digitsOnly = clean.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (digitsOnly.length == 10 || digitsOnly.length == 13) {
      if (RegExp(r'^[0-9]{9,12}[0-9Xx]$').hasMatch(digitsOnly)) {
        return lookupByIsbn(digitsOnly, categoryHint: categoryHint);
      }
    }

    final gb = await _fetchGoogleBooksList(clean);
    results.addAll(gb);

    if (results.isEmpty) {
      final ol = await _fetchOpenLibrarySearch(clean);
      results.addAll(ol);
    }

    if (categoryHint.isComicLike || results.isEmpty) {
      final ani = await _fetchAniList(clean);
      if (ani != null) {
        results.insert(0, ani);
      }
    }

    final gramediaHits = await _fetchGramediaSearch(clean);
    if (results.isEmpty && gramediaHits.isNotEmpty) {
      return gramediaHits;
    }

    if (results.isNotEmpty && gramediaHits.isNotEmpty) {
      final first = results.first;
      final match = gramediaHits.first;
      results[0] = BookLookupResult(
        title: first.title,
        subtitle: first.subtitle,
        authors: first.authors ?? match.authors,
        publisher: first.publisher ?? match.publisher,
        isbn13: first.isbn13,
        isbn10: first.isbn10,
        category: first.category,
        genre: first.genre,
        pageCount: first.pageCount,
        publishYear: first.publishYear,
        format: match.format ?? first.format,
        coverUrl: match.coverUrl ?? first.coverUrl,
        synopsis: first.synopsis,
        metadataSource: first.metadataSource,
        gramediaPrice: match.gramediaPrice,
        gramediaOriginalPrice: match.gramediaOriginalPrice,
        gramediaDiscountPct: match.gramediaDiscountPct,
        gramediaInStock: match.gramediaInStock,
        gramediaUrl: match.gramediaUrl,
        gramediaSlug: match.gramediaSlug,
        totalVolumesKnown: first.totalVolumesKnown,
      );
    }

    return results.take(8).toList();
  }

  Future<BookLookupResult?> _fetchGoogleBooks(String query) async {
    final list = await _fetchGoogleBooksList(query);
    return list.isNotEmpty ? list.first : null;
  }

  Future<List<BookLookupResult>> _fetchGoogleBooksList(String query) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.googleBooksBaseUrl}/volumes?q=${Uri.encodeQueryComponent(query)}&maxResults=5',
      );
      final resp = await _client.get(uri).timeout(_timeout);
      if (resp.statusCode != 200) return const [];
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final items = (data['items'] as List?) ?? const [];
      return items.whereType<Map<String, dynamic>>().map((raw) {
        final info = (raw['volumeInfo'] as Map<String, dynamic>?) ?? {};
        final ids = (info['industryIdentifiers'] as List?) ?? const [];
        String? isbn13;
        String? isbn10;
        for (final entry in ids.whereType<Map<String, dynamic>>()) {
          if (entry['type'] == 'ISBN_13') isbn13 = entry['identifier']?.toString();
          if (entry['type'] == 'ISBN_10') isbn10 = entry['identifier']?.toString();
        }
        final authors = (info['authors'] as List?)
            ?.map((e) => e.toString())
            .join(', ');
        final categories = (info['categories'] as List?)
            ?.map((e) => e.toString())
            .join(', ');
        final imageLinks =
            (info['imageLinks'] as Map<String, dynamic>?) ?? const {};
        var cover = (imageLinks['thumbnail'] ?? imageLinks['smallThumbnail'])
            ?.toString();
        if (cover != null && cover.startsWith('http://')) {
          cover = cover.replaceFirst('http://', 'https://');
        }
        final published = info['publishedDate']?.toString() ?? '';
        final year = int.tryParse(
          published.length >= 4 ? published.substring(0, 4) : published,
        );
        return BookLookupResult(
          title: info['title']?.toString() ?? 'Tanpa Judul',
          subtitle: info['subtitle']?.toString(),
          authors: authors,
          publisher: info['publisher']?.toString(),
          isbn13: isbn13,
          isbn10: isbn10,
          genre: categories,
          pageCount: info['pageCount'] is int ? info['pageCount'] as int : null,
          publishYear: year,
          coverUrl: cover,
          synopsis: info['description']?.toString(),
          metadataSource: MetadataSource.googleBooks,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<BookLookupResult?> _fetchOpenLibraryByIsbn(String isbn) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.openLibraryBaseUrl}/api/books?bibkeys=ISBN:$isbn&format=json&jscmd=data',
      );
      final resp = await _client.get(uri).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final entry = data['ISBN:$isbn'] as Map<String, dynamic>?;
      if (entry == null) return null;
      final authors = (entry['authors'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map((e) => e['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
      final publishers = (entry['publishers'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map((e) => e['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
      final coverMap = (entry['cover'] as Map<String, dynamic>?) ?? const {};
      return BookLookupResult(
        title: entry['title']?.toString() ?? 'Tanpa Judul',
        authors: authors?.isNotEmpty == true ? authors : null,
        publisher: publishers?.isNotEmpty == true ? publishers : null,
        isbn13: isbn.length == 13 ? isbn : null,
        isbn10: isbn.length == 10 ? isbn : null,
        pageCount: entry['number_of_pages'] is int
            ? entry['number_of_pages'] as int
            : null,
        coverUrl: (coverMap['large'] ?? coverMap['medium'])?.toString(),
        metadataSource: MetadataSource.openLibrary,
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<BookLookupResult>> _fetchOpenLibrarySearch(String query) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.openLibraryBaseUrl}/search.json?q=${Uri.encodeQueryComponent(query)}&limit=5',
      );
      final resp = await _client.get(uri).timeout(_timeout);
      if (resp.statusCode != 200) return const [];
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final docs = (data['docs'] as List?) ?? const [];
      return docs.whereType<Map<String, dynamic>>().map((doc) {
        final coverId = doc['cover_i'];
        final coverUrl = coverId != null
            ? 'https://covers.openlibrary.org/b/id/$coverId-L.jpg'
            : null;
        final isbns = (doc['isbn'] as List?)?.map((e) => e.toString()) ?? [];
        final isbn13 = isbns.firstWhere((e) => e.length == 13, orElse: () => '');
        return BookLookupResult(
          title: doc['title']?.toString() ?? 'Tanpa Judul',
          authors: (doc['author_name'] as List?)?.join(', '),
          publisher: (doc['publisher'] as List?)?.take(1).join(', '),
          isbn13: isbn13.isNotEmpty ? isbn13 : null,
          publishYear: doc['first_publish_year'] is int
              ? doc['first_publish_year'] as int
              : null,
          coverUrl: coverUrl,
          metadataSource: MetadataSource.openLibrary,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<BookLookupResult?> _fetchAniList(String query) async {
    const gql = r'''
      query ($search: String) {
        Media(search: $search, type: MANGA) {
          title { romaji english native }
          description(asHtml: false)
          volumes
          genres
          coverImage { large extraLarge }
          format
        }
      }
    ''';
    try {
      final resp = await _client
          .post(
            Uri.parse(AppConfig.anilistGraphqlUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'query': gql,
              'variables': {'search': query},
            }),
          )
          .timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final media = (data['data'] as Map<String, dynamic>?)?['Media']
          as Map<String, dynamic>?;
      if (media == null) return null;
      final titles = (media['title'] as Map<String, dynamic>?) ?? const {};
      final title = (titles['english'] ?? titles['romaji'] ?? titles['native'])
          ?.toString();
      if (title == null || title.isEmpty) return null;
      final coverMap =
          (media['coverImage'] as Map<String, dynamic>?) ?? const {};
      final isLightNovel =
          media['format']?.toString().toUpperCase() == 'NOVEL';
      return BookLookupResult(
        title: title,
        category: isLightNovel ? ItemCategory.lightNovel : ItemCategory.manga,
        genre: (media['genres'] as List?)?.take(3).join(', '),
        coverUrl: (coverMap['extraLarge'] ?? coverMap['large'])?.toString(),
        synopsis: media['description']?.toString(),
        totalVolumesKnown:
            media['volumes'] is int ? media['volumes'] as int : null,
        metadataSource: MetadataSource.anilist,
      );
    } catch (_) {
      return null;
    }
  }

  Future<BookLookupResult> _enrichWithGramedia(BookLookupResult base) async {
    final hits = await _fetchGramediaSearch(base.title);
    if (hits.isEmpty) return base;
    final match = hits.first;
    return BookLookupResult(
      title: base.title,
      subtitle: base.subtitle,
      authors: base.authors ?? match.authors,
      publisher: base.publisher ?? match.publisher,
      isbn13: base.isbn13,
      isbn10: base.isbn10,
      category: base.category,
      genre: base.genre,
      pageCount: base.pageCount,
      publishYear: base.publishYear,
      format: match.format ?? base.format,
      coverUrl: match.coverUrl ?? base.coverUrl,
      synopsis: base.synopsis,
      metadataSource: base.metadataSource,
      gramediaPrice: match.gramediaPrice,
      gramediaOriginalPrice: match.gramediaOriginalPrice,
      gramediaDiscountPct: match.gramediaDiscountPct,
      gramediaInStock: match.gramediaInStock,
      gramediaUrl: match.gramediaUrl,
      gramediaSlug: match.gramediaSlug,
      totalVolumesKnown: base.totalVolumesKnown,
    );
  }

  /// Public wrapper around Gramedia's official `/ai/search` endpoint (title query only).
  Future<List<BookLookupResult>> searchGramediaByTitle(String titleQuery) =>
      _fetchGramediaSearch(titleQuery);

  /// Calls Gramedia official `/ai/search` endpoint using a *title* query only.
  Future<List<BookLookupResult>> _fetchGramediaSearch(String titleQuery) async {
    final trimmed = titleQuery.trim();
    if (trimmed.isEmpty) return const [];
    // Guard: never send bare ISBN digits directly to Gramedia /ai/search.
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if ((digitsOnly.length == 10 || digitsOnly.length == 13) &&
        RegExp(r'^[0-9]{9,12}[0-9Xx]$').hasMatch(digitsOnly)) {
      return const [];
    }
    try {
      final uri = Uri.parse(
        '${AppConfig.gramediaBaseUrl}/ai/search?q=${Uri.encodeQueryComponent(trimmed)}',
      );
      final resp = await _client.get(
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(_timeout);
      if (resp.statusCode != 200) return const [];
      final decoded = jsonDecode(resp.body);
      final rawItems = _extractList(decoded, ['products', 'results', 'items', 'data']);
      return rawItems.whereType<Map<String, dynamic>>().map((item) {
        final rawPrice = item['price'];
        final priceMap =
            rawPrice is Map<String, dynamic> ? rawPrice : const <String, dynamic>{};
        final price = _num(
          priceMap['current'] ??
              (rawPrice is Map ? null : rawPrice) ??
              item['final_price'] ??
              item['current_price'],
        );
        final origPrice = _num(
          priceMap['original'] ??
              item['original_price'] ??
              item['base_price'] ??
              item['strikethrough_price'],
        );
        var disc = _num(
              priceMap['discount_percent'] ??
                  priceMap['discount_pct'] ??
                  item['discount_percent'] ??
                  item['discount_pct'] ??
                  item['discount'],
            ) ??
            0;
        if (disc == 0 && origPrice != null && price != null && origPrice > price) {
          disc = ((origPrice - price) / origPrice) * 100;
        }
        final urlRaw = (item['url'] ?? item['product_url'] ?? item['link'])?.toString();
        final slug = item['slug']?.toString();
        final fullUrl = urlRaw == null
            ? (slug != null ? '${AppConfig.gramediaBaseUrl}/products/$slug' : null)
            : (urlRaw.startsWith('http') ? urlRaw : '${AppConfig.gramediaBaseUrl}$urlRaw');
        final cover = (item['image'] ?? item['thumbnail'] ?? item['cover_url'] ?? item['image_url'])?.toString();
        return BookLookupResult(
          title: (item['name'] ?? item['title'] ?? titleQuery).toString(),
          authors: item['author']?.toString(),
          publisher: item['publisher']?.toString(),
          format: item['format']?.toString(),
          coverUrl: cover,
          metadataSource: MetadataSource.gramedia,
          gramediaPrice: price,
          gramediaOriginalPrice: origPrice,
          gramediaDiscountPct: disc,
          gramediaInStock: item['in_stock'] is bool ? item['in_stock'] as bool : true,
          gramediaUrl: fullUrl,
          gramediaSlug: slug,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<GramediaPromo>> fetchGramediaPromos() async {
    final promos = <GramediaPromo>[];
    try {
      final resp = await _client
          .get(Uri.parse('${AppConfig.gramediaBaseUrl}/ai/promos'))
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final list = _extractList(decoded, ['promos', 'data', 'items']);
        for (final item in list.whereType<Map<String, dynamic>>()) {
          promos.add(
            GramediaPromo(
              title: (item['title'] ?? item['name'] ?? 'Promo Gramedia').toString(),
              subtitle: item['description']?.toString(),
              period: (item['period'] ?? item['end_date'])?.toString(),
              badge: item['badge']?.toString() ?? 'PROMO',
              discountLabel: item['discount']?.toString(),
              url: item['url']?.toString(),
              imageUrl: (item['image'] ?? item['banner'])?.toString(),
            ),
          );
        }
      }
    } catch (_) {
      // Fallback handled in UI with live/cached indicator.
    }
    return promos;
  }

  Future<List<GramediaPromo>> fetchGramediaFlashSale() async {
    final promos = <GramediaPromo>[];
    try {
      final resp = await _client
          .get(Uri.parse('${AppConfig.gramediaBaseUrl}/ai/flash-sale'))
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final list = _extractList(decoded, ['products', 'items', 'flash_sale', 'data']);
        for (final item in list.whereType<Map<String, dynamic>>()) {
          final rawPrice = item['price'];
          final priceMap = rawPrice is Map<String, dynamic>
              ? rawPrice
              : const <String, dynamic>{};
          final price = _num(
            priceMap['current'] ??
                (rawPrice is Map ? null : rawPrice) ??
                item['final_price'] ??
                item['current_price'],
          );
          final origPrice = _num(
            priceMap['original'] ??
                item['original_price'] ??
                item['base_price'],
          );
          var disc = _num(
            priceMap['discount_percent'] ??
                priceMap['discount_pct'] ??
                item['discount_percent'] ??
                item['discount_pct'] ??
                item['discount'],
          );
          if ((disc == null || disc == 0) &&
              origPrice != null &&
              price != null &&
              origPrice > price) {
            disc = ((origPrice - price) / origPrice) * 100;
          }
          promos.add(
            GramediaPromo(
              title: (item['name'] ?? item['title'] ?? 'Flash Sale').toString(),
              subtitle: item['author']?.toString(),
              badge: 'FLASH SALE',
              discountLabel: disc != null && disc > 0 ? '-${disc.round()}%' : null,
              url: item['url']?.toString(),
              imageUrl: (item['image'] ?? item['thumbnail'])?.toString(),
              isFlashSale: true,
            ),
          );
        }
      }
    } catch (_) {
      // Graceful offline fallback.
    }
    return promos;
  }

  List<dynamic> _extractList(dynamic decoded, List<String> keys) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      for (final k in keys) {
        final val = decoded[k];
        if (val is List) return val;
      }
    }
    return const [];
  }

  double? _num(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final cleaned = value.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }
}
