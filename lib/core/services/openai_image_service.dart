import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Generates character portrait images using OpenAI's dall-e-3 model.
/// On web, routes through Firebase Cloud Function proxy to avoid CORS.
class OpenAIImageService {
  OpenAIImageService._();
  static final instance = OpenAIImageService._();

  static const String _apiKey =
      'YOUR_OPENAI_API_KEY';

  final _dio = Dio(BaseOptions(
    baseUrl: kIsWeb
        ? 'https://us-central1-hire-horizon-c47c7.cloudfunctions.net/apiOpenAI'
        : 'https://api.openai.com/v1',
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 90),
  ));

  /// In-memory cache: key = "characterName|franchiseName"
  final Map<String, Uint8List> _cache = {};

  /// Generate a character portrait. Returns raw image bytes or null on failure.
  Future<Uint8List?> generatePortrait({
    required String characterName,
    required String franchiseName,
    String? role,
  }) async {
    final cacheKey = '$characterName|$franchiseName';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey];

    try {
      final roleDesc = role != null && role.isNotEmpty ? ' ($role)' : '';
      final prompt =
          'A close-up portrait headshot of the character "$characterName"$roleDesc '
          'from the franchise "$franchiseName". '
          'The character must look EXACTLY like their official appearance — '
          'correct hairstyle, hair color, eye color, skin tone, facial features, '
          'and any signature accessories or markings. '
          'Animated/stylized art style, vibrant colors, dark moody background, '
          'dramatic lighting. Head and shoulders only. No text or watermarks.';

      final response = await _dio.post(
        '/images/generations',
        options: Options(headers: {
          if (!kIsWeb) 'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': 'dall-e-3',
          'prompt': prompt,
          'n': 1,
          'size': '1024x1024',
          'quality': 'standard',
          'response_format': 'b64_json',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final images = data['data'] as List;
      if (images.isEmpty) return null;

      final b64 = images[0]['b64_json'] as String?;
      if (b64 == null) return null;

      final bytes = base64Decode(b64);
      _cache[cacheKey] = bytes;
      debugPrint('[ImageGen] Generated portrait for $characterName');
      return bytes;
    } catch (e) {
      debugPrint('[ImageGen] FAILED for $characterName: $e');
      return null;
    }
  }

  /// Generate portraits for multiple characters in parallel.
  Future<Map<String, Uint8List>> generateAll({
    required List<({String id, String name, String role})> characters,
    required String franchiseName,
  }) async {
    final futures = <String, Future<Uint8List?>>{};
    for (final c in characters) {
      futures[c.id] = generatePortrait(
        characterName: c.name,
        franchiseName: franchiseName,
        role: c.role,
      );
    }
    final results = <String, Uint8List>{};
    for (final entry in futures.entries) {
      final bytes = await entry.value;
      if (bytes != null) results[entry.key] = bytes;
    }
    return results;
  }
}
