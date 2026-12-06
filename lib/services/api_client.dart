import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

/// HTTP client terpusat yang menyisipkan header, Bearer token, dan menangani error API secara seragam.
class ApiClient {
  final TokenStorage tokenStorage;
  final http.Client _client;

  /// Callback global ketika endpoint terproteksi mengembalikan 401 Unauthorized.
  VoidCallback? onUnauthorized;

  ApiClient({
    required this.tokenStorage,
    http.Client? client,
    this.onUnauthorized,
  }) : _client = client ?? http.Client();

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${ApiConfig.baseUrl}$cleanPath');
    if (queryParams == null || queryParams.isEmpty) return uri;

    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        filtered[key] = value.toString();
      }
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, String>> _buildHeaders({
    bool isJson = true,
    bool withAuth = true,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (withAuth) {
      final token = await tokenStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path, queryParams);
      final headers = await _buildHeaders(isJson: true, withAuth: withAuth);
      return _client.get(uri, headers: headers);
    }, withAuth: withAuth);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path);
      final headers = await _buildHeaders(isJson: true, withAuth: withAuth);
      return _client.post(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    }, withAuth: withAuth);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path);
      final headers = await _buildHeaders(isJson: true, withAuth: withAuth);
      return _client.put(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    }, withAuth: withAuth);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path);
      final headers = await _buildHeaders(isJson: true, withAuth: withAuth);
      return _client.patch(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
    }, withAuth: withAuth);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path);
      final headers = await _buildHeaders(isJson: true, withAuth: withAuth);
      return _client.delete(uri, headers: headers);
    }, withAuth: withAuth);
  }

  /// Mengirim request POST multipart/form-data (untuk upload avatar dan poster).
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    bool withAuth = true,
  }) async {
    return _send(() async {
      final uri = _buildUri(path);
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(
        await _buildHeaders(isJson: false, withAuth: withAuth),
      );
      request.fields.addAll(fields);
      if (fileField != null && filePath != null && filePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(fileField, filePath),
        );
      }
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    }, withAuth: withAuth);
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn, {
    required bool withAuth,
  }) async {
    try {
      final response = await requestFn().timeout(const Duration(seconds: 20));
      return await _handleResponse(response, withAuth: withAuth);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Gagal menghubungi server. Silakan coba lagi.',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Terjadi kesalahan tidak terduga: $e',
      );
    }
  }

  Future<Map<String, dynamic>> _handleResponse(
    http.Response response, {
    required bool withAuth,
  }) async {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        // Respons bukan JSON valid; ditangani di bawah.
      }
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      return decoded;
    }

    final serverMessage = decoded['message']?.toString();

    // 1) 401 Unauthorized: hapus token tersimpan & kembali ke Login (untuk endpoint terproteksi).
    if (status == 401) {
      if (withAuth) {
        await tokenStorage.clearToken();
        onUnauthorized?.call();
      }
      throw ApiException(
        statusCode: 401,
        message: serverMessage ?? 'Sesi berakhir. Silakan login kembali.',
      );
    }

    // 2) 403 Forbidden
    if (status == 403) {
      throw ApiException(
        statusCode: 403,
        message: serverMessage ?? 'Anda tidak memiliki akses untuk tindakan ini.',
      );
    }

    // 3) 422 Validasi Laravel ({ message, errors: { field: [pesan] } })
    // 4) 422 Aturan bisnis ({ success: false, message })
    if (status == 422) {
      final parsedErrors = <String, List<String>>{};
      final rawErrors = decoded['errors'];
      if (rawErrors is Map<String, dynamic>) {
        rawErrors.forEach((key, value) {
          if (value is List) {
            parsedErrors[key] = value.map((e) => e.toString()).toList();
          }
        });
      }
      throw ApiException(
        statusCode: 422,
        message: serverMessage ?? 'Data yang dikirim tidak valid.',
        fieldErrors: parsedErrors,
      );
    }

    // 5) 404 Not Found & error lainnya
    if (status == 404) {
      throw ApiException(
        statusCode: 404,
        message: serverMessage ?? 'Data tidak ditemukan.',
      );
    }

    throw ApiException(
      statusCode: status,
      message: serverMessage ?? 'Terjadi kesalahan pada server (kode $status).',
    );
  }
}
