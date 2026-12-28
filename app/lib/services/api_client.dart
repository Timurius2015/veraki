import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, [this.statusCode = 0]);

  @override
  String toString() => message;
}

class ApiClient {
  static const String _tokenKey = 'veraki_session_token';
  static const String _customBaseKey = 'veraki_api_base_url';
  static const String _definedBase = String.fromEnvironment('API_BASE_URL');

  String _baseUrl = '';
  String? _token;

  String get baseUrl => _baseUrl;
  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final savedBase = prefs.getString(_customBaseKey);

    if (savedBase != null && savedBase.trim().isNotEmpty) {
      _baseUrl = _normalizeBase(savedBase);
    } else if (_definedBase.trim().isNotEmpty) {
      _baseUrl = _normalizeBase(_definedBase);
    } else if (kIsWeb) {
      // On web, use same origin when served by the backend or localhost:3001 in dev
      final uri = Uri.base;
      if (uri.port == 3001 || uri.scheme == 'https') {
        _baseUrl = '';
      } else {
        _baseUrl = '${uri.scheme}://${uri.host}:3001';
      }
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator reaches host machine via 10.0.2.2
      _baseUrl = 'http://10.0.2.2:3001';
    } else {
      _baseUrl = 'http://127.0.0.1:3001';
    }
  }

  String _normalizeBase(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  Future<void> setBaseUrl(String raw) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = _normalizeBase(raw);
    _baseUrl = cleaned;
    if (cleaned.isEmpty) {
      await prefs.remove(_customBaseKey);
    } else {
      await prefs.setString(_customBaseKey, cleaned);
    }
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  String get _deviceLabel {
    if (kIsWeb) return 'Web-Browser';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android App (min. Android 7)';
      case TargetPlatform.iOS:
        return 'iPhone App (iOS)';
      default:
        return 'Desktop App';
    }
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Map<String, String> _headers({bool withAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    http.Response resp;
    try {
      final uri = _uri(path);
      final headers = _headers(withAuth: withAuth);
      switch (method) {
        case 'GET':
          resp = await http.get(uri, headers: headers).timeout(const Duration(seconds: 25));
          break;
        case 'POST':
          resp = await http
              .post(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'PATCH':
          resp = await http
              .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 20));
          break;
        case 'DELETE':
          resp = await http.delete(uri, headers: headers).timeout(const Duration(seconds: 20));
          break;
        default:
          throw ApiException('Nicht unterstützte Methode: $method');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        'Server nicht erreichbar. Prüfe die Verbindung (${_baseUrl.isEmpty ? "gleiche Domain" : _baseUrl}).',
      );
    }

    Map<String, dynamic> decoded = {};
    if (resp.body.isNotEmpty) {
      try {
        final raw = jsonDecode(resp.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}
    }

    if (resp.statusCode >= 400) {
      final msg = decoded['error']?.toString() ?? 'Anfrage fehlgeschlagen (${resp.statusCode}).';
      throw ApiException(msg, resp.statusCode);
    }
    return decoded;
  }

  Future<ApiMeta> fetchMeta() async {
    final data = await _request('GET', '/api/meta', withAuth: false);
    return ApiMeta.fromJson(data);
  }

  Future<UserProfile> fetchMe() async {
    final data = await _request('GET', '/api/me');
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<UserProfile> updatePreferences({
    String? displayName,
    List<String>? preferredProviders,
    bool? autoProofread,
  }) async {
    final payload = <String, dynamic>{};
    if (displayName != null) payload['displayName'] = displayName;
    if (preferredProviders != null) payload['preferredProviders'] = preferredProviders;
    if (autoProofread != null) payload['autoProofread'] = autoProofread;
    final data = await _request('PATCH', '/api/me', body: payload);
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<UserProfile> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final data = await _request('POST', '/api/auth/register', withAuth: false, body: {
      'displayName': displayName,
      'email': email,
      'password': password,
      'deviceLabel': _deviceLabel,
    });
    await setToken(data['token']?.toString());
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<UserProfile> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final data = await _request('POST', '/api/auth/login', withAuth: false, body: {
      'email': email,
      'password': password,
      'deviceLabel': _deviceLabel,
    });
    await setToken(data['token']?.toString());
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<({String phone, String deliveryMode, String? demoCode})> requestPhoneOtp(
    String phone,
  ) async {
    final data = await _request('POST', '/api/auth/phone/request-otp', withAuth: false, body: {
      'phone': phone,
    });
    return (
      phone: data['phone']?.toString() ?? phone,
      deliveryMode: data['deliveryMode']?.toString() ?? 'demo',
      demoCode: data['demoCode']?.toString(),
    );
  }

  Future<UserProfile> verifyPhoneOtp({
    required String phone,
    required String code,
    String? displayName,
  }) async {
    final data = await _request('POST', '/api/auth/phone/verify-otp', withAuth: false, body: {
      'phone': phone,
      'code': code,
      if (displayName != null && displayName.trim().isNotEmpty) 'displayName': displayName.trim(),
      'deviceLabel': _deviceLabel,
    });
    await setToken(data['token']?.toString());
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<UserProfile> loginWithGoogle({String? idToken, String? demoEmail, String? demoName}) async {
    final data = await _request('POST', '/api/auth/google', withAuth: false, body: {
      'idToken': ?idToken,
      'demoEmail': ?demoEmail,
      'demoName': ?demoName,
      'deviceLabel': _deviceLabel,
    });
    await setToken(data['token']?.toString());
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<UserProfile> loginWithFacebook({
    String? accessToken,
    String? demoEmail,
    String? demoName,
  }) async {
    final data = await _request('POST', '/api/auth/facebook', withAuth: false, body: {
      'accessToken': ?accessToken,
      'demoEmail': ?demoEmail,
      'demoName': ?demoName,
      'deviceLabel': _deviceLabel,
    });
    await setToken(data['token']?.toString());
    return UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/api/auth/logout');
    } catch (_) {}
    await setToken(null);
  }

  Future<List<ConversationItem>> fetchConversations() async {
    final data = await _request('GET', '/api/conversations');
    final list = data['conversations'] as List? ?? [];
    return list
        .map((e) => ConversationItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final data = await _request('GET', '/api/conversations/$conversationId/messages');
    final list = data['messages'] as List? ?? [];
    return list.map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> deleteConversation(String conversationId) async {
    await _request('DELETE', '/api/conversations/$conversationId');
  }

  Future<void> renameConversation(String conversationId, String title) async {
    await _request('PATCH', '/api/conversations/$conversationId', body: {'title': title});
  }

  Future<({ConversationItem conversation, ChatMessage userMessage, ChatMessage assistantMessage})>
      sendMessage({
    String? conversationId,
    required String content,
    required List<String> providers,
    required bool autoProofread,
  }) async {
    final path = conversationId == null
        ? '/api/chat'
        : '/api/conversations/$conversationId/messages';
    final data = await _request('POST', path, body: {
      'content': content,
      'providers': providers,
      'autoProofread': autoProofread,
    });
    return (
      conversation: ConversationItem.fromJson(Map<String, dynamic>.from(data['conversation'] as Map)),
      userMessage: ChatMessage.fromJson(Map<String, dynamic>.from(data['userMessage'] as Map)),
      assistantMessage:
          ChatMessage.fromJson(Map<String, dynamic>.from(data['assistantMessage'] as Map)),
    );
  }
}
