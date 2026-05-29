import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:http/http.dart' as http;
import '/app/services/database_service.dart';
import '/app/services/data_export_service.dart';

/// HTTP server for serving medication data over LAN
class NetworkTransferService {
  static const int _defaultPort = 8765;
  HttpServer? _server;

  /// Start HTTP server that serves exported data
  Future<int> startServer({String mode = 'full', int port = _defaultPort}) async {
    final handler = shelf.Pipeline()
        .addMiddleware(shelf.logRequests())
        .addHandler(_createHandler(mode));

    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
    return _server!.port;
  }

  shelf.Handler _createHandler(String mode) {
    return (shelf.Request request) async {
      if (request.method == 'GET' && request.url.path == 'data') {
        try {
          final db = await DatabaseService.database;
          final medicines = await db.query('medicines');

          List<Map<String, dynamic>>? schedules;
          List<Map<String, dynamic>>? history;
          if (mode == 'full') {
            schedules = await db.query('schedules');
            history = await db.query('history');
          }

          final exportMap = DataExportService.export(
            mode: mode,
            medicines: medicines,
            schedules: schedules,
            history: history,
          );

          final jsonStr = jsonEncode(exportMap);
          return shelf.Response.ok(
            jsonStr,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Access-Control-Allow-Origin': '*',
            },
          );
        } catch (e) {
          return shelf.Response.internalServerError(
            body: jsonEncode({'error': e.toString()}),
          );
        }
      }

      if (request.method == 'GET' && request.url.path == 'ping') {
        return shelf.Response.ok(
          jsonEncode({'status': 'ok', 'app': 'med_reminder'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      return shelf.Response.notFound('Not found');
    };
  }

  Future<void> stopServer() async {
    await _server?.close(force: true);
    _server = null;
  }

  bool get isRunning => _server != null;

  /// Fetch data from a remote device
  static Future<ImportResult> fetchData(String ip, {int port = _defaultPort}) async {
    final uri = Uri.parse('http://$ip:$port/data');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Server returned ${response.statusCode}');
    }

    return DataExportService.import(response.body);
  }

  /// Check if a remote server is reachable
  static Future<bool> ping(String ip, {int port = _defaultPort}) async {
    try {
      final uri = Uri.parse('http://$ip:$port/ping');
      final response = await http.get(uri).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
