import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'domain.dart';

class DemoStore {
  static const _platform = MethodChannel('id.worganice/storage');
  Future<File> _file() async {
    final path = await _platform.invokeMethod<String>('filesDir');
    if (path == null) throw StateError('Penyimpanan aplikasi tidak tersedia.');
    return File('$path/demo-v1.json');
  }

  Future<RecordData> load() async {
    final file = await _file();
    return await file.exists()
        ? decodeRow(await file.readAsString())
        : demoData();
  }

  Future<void> save(RecordData db) async {
    final file = await _file();
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(db), flush: true);
    await temp.rename(file.path);
  }
}

RecordData decodeRow(String raw) =>
    (jsonDecode(raw) as Map?)?.cast<String, dynamic>() ?? {};

class CloudStore {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const url = String.fromEnvironment('FIREBASE_DATABASE_URL');
  static bool get configured =>
      apiKey.isNotEmpty &&
      RegExp(
        r'^https://[a-z0-9-]+\.(firebaseio\.com|[a-z0-9-]+\.firebasedatabase\.app)/?$',
      ).hasMatch(url);
  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  String? _token;
  String? _etag;
  String? client;
  bool admin = false;

  Future<({RecordData body, String? tag})> _send(
    String method,
    Uri uri, {
    Object? payload,
    Map<String, String> headers = const {},
  }) async {
    final req = await _http
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 8));
    req.followRedirects = false;
    headers.forEach(req.headers.set);
    if (payload != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(payload));
    }
    final response = await req.close().timeout(const Duration(seconds: 10));
    final raw = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 412) {
      throw StateError('Data berubah. Muat ulang sebelum menyimpan lagi.');
    }
    if (response.statusCode >= 300) {
      throw StateError('Permintaan gagal. Periksa akun, izin, atau koneksi.');
    }
    return (body: decodeRow(raw), tag: response.headers.value('etag'));
  }

  Uri _ref(String path) => Uri.parse(
    '${url.replaceFirst(RegExp(r'/$'), '')}/$path.json',
  ).replace(queryParameters: {'auth': _token!});

  Future<RecordData> login(String email, String password) async {
    if (!configured) throw StateError('Build ini belum terhubung ke Firebase.');
    try {
      final access = await _send(
        'POST',
        Uri.https(
          'identitytoolkit.googleapis.com',
          '/v1/accounts:signInWithPassword',
          {'key': apiKey},
        ),
        payload: {
          'email': email,
          'password': password,
          'returnSecureToken': true,
        },
      );
      _token = access.body['idToken'];
      final uid = access.body['localId'];
      final profile = (await _send('GET', _ref('profiles/$uid'))).body;
      admin = profile['role'] == 'ADMIN_WO';
      client = profile['client_id'] as String?;
      if (profile['active'] != true ||
          (!admin &&
              (profile['role'] != 'CLIENT' ||
                  client == null ||
                  !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(client!)))) {
        throw StateError('Akun belum aktif atau belum ditautkan.');
      }
      return await load();
    } catch (_) {
      logout();
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    await _send(
      'POST',
      Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:sendOobCode', {
        'key': apiKey,
      }),
      payload: {'email': email, 'requestType': 'PASSWORD_RESET'},
    );
  }

  Future<RecordData> load() async {
    if (!admin) {
      return (await _send('GET', _ref('workspace/views/$client'))).body;
    }
    final data = await _send(
      'GET',
      _ref('workspace'),
      headers: {'X-Firebase-ETag': 'true'},
    );
    _etag = data.tag;
    return (data.body['data'] as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<void> save(RecordData db) async {
    final tag = _etag;
    if (!admin || tag == null) {
      throw StateError('Muat ulang data sebelum menyimpan.');
    }
    final views = {
      for (final c in rows(db, 'clients'))
        if (c['status'] == 'Aktif')
          c['id'].toString(): projection(db, '${c['id']}'),
    };
    await _send(
      'PUT',
      _ref('workspace'),
      payload: {'data': db, 'views': views},
      headers: {'if-match': tag},
    );
    _etag = null;
  }

  void logout() {
    _token = null;
    _etag = null;
    admin = false;
    client = null;
  }

  void dispose() => _http.close(force: true);
}
