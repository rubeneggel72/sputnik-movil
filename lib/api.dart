import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException(this.mensaje, {this.sesion = false});

  final String mensaje;
  final bool sesion;

  @override
  String toString() => mensaje;
}

class Api {
  static const _baseKey = 'sputnik.base';
  static const _cookieKey = 'sputnik.cookie';

  String base = Platform.isAndroid ? 'http://10.0.2.2:3000' : 'http://127.0.0.1:3000';
  String? cookie;

  Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    base = prefs.getString(_baseKey) ?? base;
    cookie = prefs.getString(_cookieKey);
  }

  Future<void> guardar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseKey, base);
    if (cookie == null) {
      await prefs.remove(_cookieKey);
    } else {
      await prefs.setString(_cookieKey, cookie!);
    }
  }

  void fijarServidor(String valor) {
    var texto = valor.trim();
    while (texto.endsWith('/')) {
      texto = texto.substring(0, texto.length - 1);
    }
    if (texto.isEmpty) {
      throw ApiException('Indicá la dirección del servidor.');
    }
    if (!texto.startsWith('http://') && !texto.startsWith('https://')) {
      texto = 'http://$texto';
    }
    final uri = Uri.tryParse(texto);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw ApiException('La dirección del servidor no es válida.');
    }
    base = texto;
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _enviar('GET', path, query: query);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) {
    return _enviar('POST', path, body: body);
  }

  Future<Map<String, dynamic>> leerEtiqueta(List<int> bytes) {
    return _enviarFoto('/api/etiquetas', bytes, const {});
  }

  Future<Map<String, dynamic>> enviarFoto(String tipo, List<int> bytes, {String? clase}) async {
    return _enviarFoto('/api/documentos', bytes, {
      'tipo': tipo,
      if (clase != null && clase.isNotEmpty) 'clase': clase,
    });
  }

  Future<Map<String, dynamic>> _enviarFoto(String path, List<int> bytes, Map<String, String> campos) async {
    final pedido = http.MultipartRequest('POST', Uri.parse('$base$path'));
    pedido.headers['Accept'] = 'application/json';
    if (cookie != null) pedido.headers['Cookie'] = cookie!;
    pedido.fields.addAll(campos);
    pedido.files.add(http.MultipartFile.fromBytes(
      'foto',
      bytes,
      filename: 'documento.jpg',
      contentType: MediaType('image', 'jpeg'),
    ));
    try {
      final enviado = await pedido.send().timeout(const Duration(seconds: 100));
      final res = await http.Response.fromStream(enviado);
      _tomarCookie(res);
      return _leer(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('El servidor no respondió.');
    } on SocketException {
      throw ApiException('No se pudo conectar con el servidor.');
    } on http.ClientException {
      throw ApiException('No se pudo conectar con el servidor.');
    } on FormatException {
      throw ApiException('El servidor no respondió como la aplicación espera.');
    }
  }

  Future<Map<String, dynamic>> _enviar(
    String metodo,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$base$path').replace(
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (cookie != null) 'Cookie': cookie!,
    };
    try {
      final Future<http.Response> pedido = switch (metodo) {
        'POST' => http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        _ => http.get(uri, headers: headers),
      };
      final res = await pedido.timeout(const Duration(seconds: 25));
      _tomarCookie(res);
      return _leer(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('El servidor no respondió.');
    } on SocketException {
      throw ApiException('No se pudo conectar con el servidor.');
    } on http.ClientException {
      throw ApiException('No se pudo conectar con el servidor.');
    } on FormatException {
      throw ApiException('El servidor no respondió como la aplicación espera.');
    }
  }

  void _tomarCookie(http.Response res) {
    final raw = res.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    final parte = raw.split(';').first.trim();
    if (parte.startsWith('sputnik.sid=')) cookie = parte;
  }

  Map<String, dynamic> _leer(http.Response res) {
    final tipo = res.headers['content-type'] ?? '';
    Map<String, dynamic>? data;
    if (tipo.contains('json') && res.body.isNotEmpty) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) data = Map<String, dynamic>.from(decoded);
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && data != null) return data;
    final mensaje = data?['error']?.toString();
    final sesion = res.statusCode == 401;
    if (sesion) cookie = null;
    throw ApiException(
      mensaje ?? (sesion ? 'Tenés que iniciar sesión.' : 'No se pudo completar la operación.'),
      sesion: sesion,
    );
  }
}
