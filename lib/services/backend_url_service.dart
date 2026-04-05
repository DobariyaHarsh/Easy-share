library;

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class BackendUrlService {
  BackendUrlService._internal();
  static final BackendUrlService _instance = BackendUrlService._internal();
  factory BackendUrlService() => _instance;

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _activeBaseUrlKey = 'active_base_url';
  static const String _knownBaseUrlsKey = 'known_base_urls';

  String? _cachedBaseUrl;

  List<String> get _defaultBaseUrls => [
    ApiConfig.baseUrl,
    'http://10.0.2.2:5000',
    'http://127.0.0.1:5000',
  ];

  String _normalizeUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<String?> getSavedActiveBaseUrl() async {
    return await _storage.read(key: _activeBaseUrlKey);
  }

  Future<List<String>> getKnownBaseUrls() async {
    final knownRaw = await _storage.read(key: _knownBaseUrlsKey);
    List<String> known = [];

    if (knownRaw != null && knownRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(knownRaw);
        if (decoded is List) {
          known = decoded.whereType<String>().map(_normalizeUrl).toList();
        }
      } catch (_) {
        known = [];
      }
    }

    

    final all = [...known, ..._defaultBaseUrls.map(_normalizeUrl)];
    return all.toSet().toList();
  }

  Future<void> _persistKnownBaseUrls(List<String> urls) async {
    final normalized = urls.map(_normalizeUrl).toSet().toList();
    await _storage.write(key: _knownBaseUrlsKey, value: jsonEncode(normalized));
  }

  Future<void> addKnownBaseUrl(String baseUrl) async {
    final normalized = _normalizeUrl(baseUrl);
    if (normalized.isEmpty) return;
    final known = await getKnownBaseUrls();
    if (!known.contains(normalized)) {
      known.insert(0, normalized);
      await _persistKnownBaseUrls(known);
    }
  }
  

  Future<void> setActiveBaseUrl(
    String baseUrl, {
    bool addToKnown = true,
  }) async {
    final normalized = _normalizeUrl(baseUrl);
    if (normalized.isEmpty) return;

    await _storage.write(key: _activeBaseUrlKey, value: normalized);
    _cachedBaseUrl = normalized;

    if (addToKnown) {
      await addKnownBaseUrl(normalized);
    }
  }

  Future<bool> isReachable(
    String baseUrl, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      final response = await http
          .get(Uri.parse('${_normalizeUrl(baseUrl)}/'))
          .timeout(timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<String> getBaseUrl({bool validate = false}) async {
    if (!validate && _cachedBaseUrl != null) {
      return _cachedBaseUrl!;
    }

    final savedActive = await getSavedActiveBaseUrl();
    if (savedActive != null) {
      final normalizedSaved = _normalizeUrl(savedActive);
      if (!validate || await isReachable(normalizedSaved)) {
        _cachedBaseUrl = normalizedSaved;
        return normalizedSaved;
      }
    }

    final known = await getKnownBaseUrls();
    for (final url in known) {
      if (!validate || await isReachable(url)) {
        _cachedBaseUrl = url;
        if (validate) {
          await setActiveBaseUrl(url, addToKnown: false);
        }
        return url;
      }
    }

    _cachedBaseUrl = _normalizeUrl(ApiConfig.baseUrl);
    return _cachedBaseUrl!;
  }

  Future<List<String>> getCandidateBaseUrls({String? exclude}) async {
    final candidates = <String>[];
    final savedActive = await getSavedActiveBaseUrl();
    if (savedActive != null && savedActive.isNotEmpty) {
      candidates.add(_normalizeUrl(savedActive));
    }

    final known = await getKnownBaseUrls();
    candidates.addAll(known.map(_normalizeUrl));

    if (_cachedBaseUrl != null) {
      candidates.insert(0, _normalizeUrl(_cachedBaseUrl!));
    }

    final unique = candidates.toSet().toList();
    if (exclude == null) return unique;

    final normalizedExclude = _normalizeUrl(exclude);
    return unique.where((url) => url != normalizedExclude).toList();
  }
}
