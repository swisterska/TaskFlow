import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import 'settings_service.dart';

class AiService {
  /// Build a platform-aware list of candidate endpoints to try.
  static List<String> _candidates() {
    final s = SettingsService.instance?.settings;
    final override = s?.aiServerUrl?.trim();
    if (override != null && override.isNotEmpty) {
      // allow providing just base URL or full path
      final base = override.endsWith('/generate-schedule')
          ? override
          : override.replaceAll(RegExp(r'\/$'), '') + '/generate-schedule';
      return [base];
    }
    final baseLocal = [
      'http://localhost:3000/generate-schedule',
      'http://127.0.0.1:3000/generate-schedule',
      'http://10.0.2.2:3000/generate-schedule'
    ];
    try {
      if (Platform.isAndroid) {
        // Android emulator needs 10.0.2.2 first
        return [baseLocal[2], baseLocal[1], baseLocal[0]];
      } else if (Platform.isIOS || Platform.isMacOS) {
        // iOS/macOS simulators can use localhost
        return [baseLocal[0], baseLocal[1], baseLocal[2]];
      }
    } catch (e) {
      // Platform might not be available (web); fall back to localhost order
    }
    return baseLocal;
  }

  /// Sends a scheduling request to the local AI server. Returns parsed JSON or throws with details.
  static Future<Map<String, dynamic>> generateSchedule(
      Map<String, dynamic> payload) async {
    final tried = <String>[];
    final errors = <String, String>{};
    for (final url in _candidates()) {
      tried.add(url);
      try {
        final resp = await http.post(Uri.parse(url),
            body: jsonEncode(payload),
            headers: {
              'Content-Type': 'application/json'
            }).timeout(Duration(seconds: 30));
        final txt = resp.body;
        if (resp.statusCode == 200) {
          try {
            final body = jsonDecode(txt) as Map<String, dynamic>;
            return body;
          } catch (e) {
            // Return raw text wrapped so UI can show it
            return {'source': 'model', 'raw': txt};
          }
        } else {
          // capture server error body and continue trying
          errors[url] =
              'HTTP ${resp.statusCode}: ${txt.substring(0, txt.length > 500 ? 500 : txt.length)}';
          continue;
        }
      } catch (e) {
        errors[url] = e.toString();
        continue;
      }
    }
    final errDetails =
        errors.entries.map((e) => '${e.key} => ${e.value}').join('\n');
    throw Exception(
        'Could not reach local AI server. Tried: ${tried.join(', ')}. Details:\n$errDetails');
  }
}
