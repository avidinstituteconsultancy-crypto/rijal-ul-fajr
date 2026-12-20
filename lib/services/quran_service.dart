
import 'dart:collection';
import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

class QuranService {
  static const int pageCount = 1445;
  static const String assetPath = 'assets/quran/quran_pages.zip';
  static const String savedPageKey = 'rijal_quran_last_page';

  Archive? _archive;

  final Map<int, ArchiveFile> _pageEntries = {};
  final LinkedHashMap<int, Uint8List> _cache = LinkedHashMap();

  bool get isReady => _archive != null;

  Future<void> initialize() async {
    if (isReady) return;

    final data = await rootBundle.load(assetPath);

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );

    final decoded = ZipDecoder().decodeBytes(
      bytes,
      verify: true,
    );

    final entries = <int, ArchiveFile>{};

    final pattern = RegExp(r'^page_(\d{4})\.webp$');

    for (final entry in decoded) {
      if (!entry.isFile) continue;

      final match = pattern.firstMatch(entry.name);

      if (match == null) continue;

      final number = int.parse(match.group(1)!);

      if (number < 1 || number > pageCount) continue;

      entries[number] = entry;
    }

    if (entries.length != pageCount) {
      throw StateError(
        'Quran archive is incomplete. '
        'Expected $pageCount pages, found ${entries.length}.',
      );
    }

    _archive = decoded;
    _pageEntries.addAll(entries);
  }

  Uint8List pageBytes(int pageNumber) {
    if (!isReady) {
      throw StateError('Quran archive has not been initialized.');
    }

    if (pageNumber < 1 || pageNumber > pageCount) {
      throw RangeError('Invalid Quran page number.');
    }

    final cached = _cache.remove(pageNumber);

    if (cached != null) {
      _cache[pageNumber] = cached;
      return cached;
    }

    final entry = _pageEntries[pageNumber];

    if (entry == null) {
      throw StateError('Quran page $pageNumber was not found.');
    }

    final bytes = Uint8List.fromList(entry.content);

    _cache[pageNumber] = bytes;

    // Keep only the six most recently viewed pages in the
    // application-level image cache.
    while (_cache.length > 6) {
      _cache.remove(_cache.keys.first);
    }

    return bytes;
  }

  void dispose() {
    _cache.clear();
    _pageEntries.clear();
    _archive = null;
  }
}
