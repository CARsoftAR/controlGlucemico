import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class UpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String downloadUrl;
  final String releaseNotes;
  final bool hasUpdate;

  UpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.hasUpdate,
  });
}

class UpdateService {
  static const String githubOwner = 'CARsoftAR';
  static const String githubRepo = 'controlGlucemico';

  static const String _latestReleaseUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  /// Compara dos strings de versión semántica (ej. "1.0.0" vs "1.0.1")
  static bool isNewerVersion(String current, String latest) {
    try {
      // Remover prefijo 'v' o 'V' y sufijos de build '+1'
      final cleanCurrent = current.replaceAll(RegExp(r'^[vV]'), '').split('+').first.trim();
      final cleanLatest = latest.replaceAll(RegExp(r'^[vV]'), '').split('+').first.trim();

      final currentParts = cleanCurrent.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final latestParts = cleanLatest.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      while (currentParts.length < 3) currentParts.add(0);
      while (latestParts.length < 3) latestParts.add(0);

      for (int i = 0; i < 3; i++) {
        if (latestParts[i] > currentParts[i]) return true;
        if (latestParts[i] < currentParts[i]) return false;
      }
      return false;
    } catch (e) {
      debugPrint('Error parseando versiones: $e');
      return false;
    }
  }

  /// Consulta la API de GitHub Releases para comprobar si existe una nueva versión
  static Future<UpdateInfo?> checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final response = await http.get(
        Uri.parse(_latestReleaseUrl),
        headers: {'Accept': 'application/vnd.github.v3+json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tagName = data['tag_name'] as String? ?? '';
        final body = data['body'] as String? ?? 'Mejoras y correcciones generales.';

        String apkUrl = '';
        final assets = data['assets'] as List<dynamic>? ?? [];
        for (final asset in assets) {
          final name = asset['name'] as String? ?? '';
          if (name.endsWith('.apk')) {
            apkUrl = asset['browser_download_url'] as String? ?? '';
            break;
          }
        }

        final hasNewer = isNewerVersion(currentVersion, tagName);

        return UpdateInfo(
          latestVersion: tagName.replaceAll(RegExp(r'^[vV]'), ''),
          currentVersion: currentVersion,
          downloadUrl: apkUrl,
          releaseNotes: body,
          hasUpdate: hasNewer && apkUrl.isNotEmpty,
        );
      }
      return null;
    } catch (e) {
      debugPrint('UPDATE_CHECK_ERROR: $e');
      return null;
    }
  }

  /// Descarga el APK con reporte de progreso porcentual e inicia la instalación
  static Future<File?> downloadApk(
    String url, {
    required void Function(double progress) onProgress,
  }) async {
    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        client.close();
        return null;
      }

      final contentLength = response.contentLength ?? 0;
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/gluco_control_update.apk';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }

      final sink = file.openWrite();
      int receivedBytes = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (contentLength > 0) {
          onProgress(receivedBytes / contentLength);
        }
      }

      await sink.flush();
      await sink.close();
      client.close();

      return file;
    } catch (e) {
      debugPrint('APK_DOWNLOAD_ERROR: $e');
      return null;
    }
  }

  static const MethodChannel _updaterChannel =
      MethodChannel('com.carsoft.glucocontrol/updater');

  /// Abre el archivo APK de forma nativa en Android verificando permisos de instalación
  /// Devuelve "OK", "NEEDS_PERMISSION" o un mensaje de error legible
  static Future<String> installApk(File apkFile) async {
    if (!Platform.isAndroid) {
      return 'La instalación automática de APK solo está disponible en Android.';
    }
    try {
      final result = await _updaterChannel.invokeMethod<String>(
        'instalarApk',
        <String, dynamic>{'filePath': apkFile.path},
      );
      return result ?? 'No se obtuvo respuesta del instalador.';
    } on PlatformException catch (e) {
      debugPrint('APK_INSTALL_PLATFORM_ERROR: ${e.message}');
      return e.message ?? 'Error al invocar el instalador nativo.';
    } catch (e) {
      debugPrint('APK_INSTALL_ERROR: $e');
      return 'Error al instalar: $e';
    }
  }
}
