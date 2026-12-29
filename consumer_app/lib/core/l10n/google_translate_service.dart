import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide Google Translate client (en -> hi) with in-memory and
/// SharedPreferences caching so dynamic content across Temples, Pujas,
/// Chadhawa, Puja Store, Astrologers, and FAQs renders in natural Hindi.
class GoogleTranslateService {
  static final GoogleTranslateService _instance = GoogleTranslateService._internal();
  factory GoogleTranslateService() => _instance;
  GoogleTranslateService._internal();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  /// Bumped (debounced) whenever new translations land in the cache.
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  final Map<String, String> _memoryCache = {};
  final Set<String> _inFlight = {};
  final Set<String> _failed = {};
  SharedPreferences? _prefs;
  Timer? _notifyTimer;

  Future<void> _ensurePrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  String _cacheKey(String text) => 'hi_tr_${text.hashCode}';

  /// Returns true if the text contains ASCII English words worth translating.
  static bool needsHindiTranslation(String text) {
    final t = text.trim();
    if (t.isEmpty) return false;
    return RegExp(r'[A-Za-z]{2,}').hasMatch(t);
  }

  /// Synchronous lookup from memory/prefs cache if already translated.
  String? getCached(String text) {
    final key = text.trim();
    if (key.isEmpty) return null;
    if (_memoryCache.containsKey(key)) return _memoryCache[key];
    final stored = _prefs?.getString(_cacheKey(key));
    if (stored != null && stored.isNotEmpty) {
      _memoryCache[key] = stored;
      return stored;
    }
    return null;
  }

  /// Preloads SharedPreferences handle so synchronous cache reads work immediately.
  Future<void> warmUp() async {
    await _ensurePrefs();
  }

  void _scheduleNotify() {
    if (_notifyTimer?.isActive ?? false) return;
    _notifyTimer = Timer(const Duration(milliseconds: 180), () {
      version.value++;
    });
  }

  /// Synchronously returns cached Hindi translation if available, otherwise
  /// queues an async Google Translate request and returns [text] cleanly.
  String translateOrQueue(String text) {
    final clean = text.trim();
    if (clean.isEmpty || !needsHindiTranslation(clean)) return text;

    final cached = getCached(clean);
    if (cached != null) return cached;

    if (!_inFlight.contains(clean) && !_failed.contains(clean)) {
      translateToHindi(clean).then((res) {
        if (res != null && res.isNotEmpty) {
          _scheduleNotify();
        }
      });
    }
    return text;
  }

  /// Translates [text] from English to Hindi via Google Translate.
  /// Returns the cached or freshly translated Hindi string, or null on failure.
  Future<String?> translateToHindi(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;

    await _ensurePrefs();
    final cached = getCached(clean);
    if (cached != null) return cached;

    if (_inFlight.contains(clean) || _failed.contains(clean)) return null;
    _inFlight.add(clean);

    try {
      final response = await _dio.get(
        'https://translate.googleapis.com/translate_a/single',
        queryParameters: {
          'client': 'gtx',
          'sl': 'en',
          'tl': 'hi',
          'dt': 't',
          'q': clean,
        },
      );

      final data = response.data;
      if (data is List && data.isNotEmpty && data[0] is List) {
        final segments = data[0] as List;
        final buffer = StringBuffer();
        for (final seg in segments) {
          if (seg is List && seg.isNotEmpty && seg[0] != null) {
            buffer.write(seg[0].toString());
          }
        }
        final translated = buffer.toString().trim();
        if (translated.isNotEmpty) {
          _memoryCache[clean] = translated;
          await _prefs?.setString(_cacheKey(clean), translated);
          return translated;
        }
      }
      _failed.add(clean);
    } catch (e) {
      _failed.add(clean);
      debugPrint('[GoogleTranslateService] notice: $e');
    } finally {
      _inFlight.remove(clean);
    }
    return null;
  }
}
