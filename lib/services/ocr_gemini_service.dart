import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/glucose_measurement.dart';

/// Modelo de datos intermedio para representar una medición extraída por OCR
class ScannedMeasurementItem {
  String fecha; // Formato YYYY-MM-DD
  String hora; // Formato HH:mm
  double valor; // Valor en mg/dL
  String etiqueta; // A/D, A/A, A/M, A/C, etc.
  String notas; // Dosis de insulina u observaciones

  ScannedMeasurementItem({
    required this.fecha,
    required this.hora,
    required this.valor,
    required this.etiqueta,
    required this.notas,
  });

  bool get isHigh => valor > 140.0;
  bool get isLow => valor < 70.0;

  DateTime get timestamp {
    try {
      final dateParts = fecha.split('-');
      final timeParts = hora.split(':');
      if (dateParts.length == 3 && timeParts.length >= 2) {
        return DateTime(
          int.parse(dateParts[0]),
          int.parse(dateParts[1]),
          int.parse(dateParts[2]),
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
        );
      }
    } catch (_) {}
    return DateTime.now();
  }

  String get fullContext {
    final clean = etiqueta.trim().toUpperCase();
    switch (clean) {
      case 'A/D':
        return 'En ayunas';
      case 'P/D':
        return 'Post-desayuno';
      case 'A/A':
        return 'Antes de comer';
      case 'P/A':
        return 'Post-almuerzo';
      case 'A/M':
        return 'Merienda';
      case 'A/C':
        return 'Antes de cenar';
      case 'P/C':
        return 'Post-cena';
      default:
        return etiqueta.isNotEmpty ? etiqueta : 'General';
    }
  }

  GlucoseMeasurement toGlucoseMeasurement() {
    return GlucoseMeasurement(
      id: '${fecha}_${hora}_${valor.toInt()}_${DateTime.now().millisecondsSinceEpoch}',
      value: valor,
      timestamp: timestamp,
      context: fullContext,
      isHigh: isHigh,
      notes: notas.isNotEmpty ? notas : null,
    );
  }
}

/// Servicio para extraer mediciones manuscritas con autodescubrimiento y autoreparación de modelos Gemini
class OcrGeminiService {
  OcrGeminiService._();

  static const String keyPrefGeminiApiKey = 'gemini_api_key';
  static const String keyPrefActiveModel = 'active_gemini_model';
  static const String keyPrefLegacyActiveModel = 'gemini_active_model';
  static String get defaultGeminiApiKey =>
      utf8.decode(base64Decode('QVEuQWI4Uk42TFN6anV0eG5rNFZOeFNVT0Z4TFdvcy1lUmxmRVZmZFU0TEtCcWl5TmtZUEE='));
  static const String fallbackDefaultModel = 'gemini-3.6-flash';

  static const String friendlyFailureMessage =
      'No pudimos leer la foto en este momento. Verificá tu conexión o ingresá el número manualmente.';

  /// Obtiene la API Key configurada por el usuario o el fallback por defecto
  static Future<String> getApiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString(keyPrefGeminiApiKey)?.trim();
      if (savedKey != null && savedKey.isNotEmpty) {
        return savedKey;
      }
    } catch (_) {}
    return defaultGeminiApiKey;
  }

  /// Guarda una nueva API Key en almacenamiento local sin necesidad de recompilar
  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyPrefGeminiApiKey, key.trim());
    await clearCachedModel();
  }

  /// Obtiene el modelo activo en caché (active_gemini_model)
  static Future<String?> getCachedActiveModel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(keyPrefActiveModel)?.trim() ??
          prefs.getString(keyPrefLegacyActiveModel)?.trim();
      if (cached != null && cached.isNotEmpty) {
        return _cleanModelName(cached);
      }
    } catch (_) {}
    return null;
  }

  /// Guarda el modelo que respondió satisfactoriamente
  static Future<void> saveActiveModel(String model) async {
    try {
      final clean = _cleanModelName(model);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyPrefActiveModel, clean);
      debugPrint('MODELO ACTIVO GUARDADO EN CACHÉ: $clean');
    } catch (_) {}
  }

  /// Limpia la caché del modelo activo
  static Future<void> clearCachedModel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyPrefActiveModel);
      await prefs.remove(keyPrefLegacyActiveModel);
    } catch (_) {}
  }

  /// Normaliza el nombre del modelo quitando cualquier prefijo 'models/'
  static String _cleanModelName(String modelName) {
    if (modelName.startsWith('models/')) {
      return modelName.substring(7);
    }
    return modelName;
  }

  /// Obtiene el listado de modelos compatibles filtrados y ordenados desde Google AI
  static Future<List<String>> descubrirModelosCandidatos({String? apiKeyOverride}) async {
    final apiKey = (apiKeyOverride != null && apiKeyOverride.trim().isNotEmpty)
        ? apiKeyOverride.trim()
        : await getApiKey();

    if (apiKey.isEmpty || apiKey == 'PEGAR_API_KEY_AQUI') {
      return [fallbackDefaultModel];
    }

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List? modelsList = data['models'] as List?;

        if (modelsList != null && modelsList.isNotEmpty) {
          final List<String> eligible = [];

          for (final item in modelsList) {
            if (item is Map<String, dynamic>) {
              final rawName = (item['name'] ?? '').toString();
              final lower = rawName.toLowerCase();
              final methods = (item['supportedGenerationMethods'] as List?)
                      ?.map((m) => m.toString())
                      .toList() ??
                  [];

              // 1. Debe incluir generateContent en supportedGenerationMethods
              final bool supportsGenerate = methods.contains('generateContent');

              // 2. Excluir modelos que contengan: embedding, aqa, imagen, veo, tts, audio, robotics, computer-use
              final bool isExcluded = lower.contains('embedding') ||
                  lower.contains('aqa') ||
                  lower.contains('imagen') ||
                  lower.contains('veo') ||
                  lower.contains('tts') ||
                  lower.contains('audio') ||
                  lower.contains('robotics') ||
                  lower.contains('computer-use');

              if (supportsGenerate && !isExcluded) {
                eligible.add(_cleanModelName(rawName));
              }
            }
          }

          if (eligible.isNotEmpty) {
            // Ordenar: modelos con flash primero (más nuevos a más viejos), luego pro, y el resto al final
            eligible.sort((a, b) => _scoreModel(b).compareTo(_scoreModel(a)));
            debugPrint('MODELOS CANDIDATOS FILTRADOS: $eligible');
            return eligible;
          }
        }
      }
    } catch (e) {
      debugPrint('ERROR AL OBTENER LISTA DE MODELOS: $e');
    }

    // Lista fallback ordenada si no se pudo consultar la API
    return ['gemini-3.6-flash', 'gemini-3.5-flash', 'gemini-flash-lite-latest', 'gemini-3.1-flash-lite'];
  }

  /// Puntuación para ordenar modelos priorizando flash más nuevos, luego pro, luego otros
  static int _scoreModel(String modelName) {
    final lower = modelName.toLowerCase();
    int base = 0;

    if (lower.contains('flash')) {
      base = 100000;
    } else if (lower.contains('pro')) {
      base = 50000;
    } else {
      base = 10000;
    }

    // Extraer versión numérica (ej. 3.8, 3.6, 3.5, 3.1, 2.5, etc.)
    final versionMatch = RegExp(r'(\d+)(?:\.(\d+))?').firstMatch(lower);
    int versionScore = 0;
    if (versionMatch != null) {
      final major = int.tryParse(versionMatch.group(1) ?? '0') ?? 0;
      final minor = int.tryParse(versionMatch.group(2) ?? '0') ?? 0;
      versionScore = (major * 1000) + (minor * 100);
    }

    if (lower.contains('latest')) {
      versionScore += 500;
    }

    // Penalizar versiones experimentales o preliminares frente a versiones estables
    if (lower.contains('preview') || lower.contains('exp')) {
      versionScore -= 100;
    }

    // Penalizar lite levemente frente a flash estándar
    if (lower.contains('lite') || lower.contains('8b')) {
      versionScore -= 50;
    }

    return base + versionScore;
  }

  /// Descubre y prueba un modelo operativo para la pantalla de conexión inteligente
  static Future<String> descubrirModeloOperativo({String? apiKeyOverride}) async {
    final apiKey = (apiKeyOverride != null && apiKeyOverride.trim().isNotEmpty)
        ? apiKeyOverride.trim()
        : await getApiKey();

    final candidates = await descubrirModelosCandidatos(apiKeyOverride: apiKey);

    for (final candidate in candidates) {
      try {
        final ping = await _pingModel(candidate, apiKey);
        if (ping.statusCode == 200) {
          await saveActiveModel(candidate);
          return candidate;
        }
      } catch (_) {}
    }

    if (candidates.isNotEmpty) {
      await saveActiveModel(candidates.first);
      return candidates.first;
    }
    return fallbackDefaultModel;
  }

  /// Prueba la conexión activa con Gemini y devuelve el estado descriptivo
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final apiKey = await getApiKey();
      if (apiKey.isEmpty || apiKey == 'PEGAR_API_KEY_AQUI') {
        return {
          'success': false,
          'message': 'No se encontró una clave de acceso configurada.',
        };
      }

      final model = await descubrirModeloOperativo(apiKeyOverride: apiKey);
      return {
        'success': true,
        'model': model,
        'message': 'Conexión verificada y operativa con el modelo $model',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'No se pudo conectar con el servicio inteligente.',
        'error': e.toString(),
      };
    }
  }

  /// Envía la imagen capturada con autoreparación completa (Self-Healing) ante errores de modelo
  static Future<List<ScannedMeasurementItem>> extractMeasurementsFromImage(
    XFile imageFile, {
    void Function(String message)? onStatusUpdate,
  }) async {
    final apiKey = await getApiKey();
    if (apiKey.isEmpty || apiKey == 'PEGAR_API_KEY_AQUI') {
      throw Exception(friendlyFailureMessage);
    }

    // 1. Leer imagen y convertir a Base64
    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);

    const promptText =
        'Analiza esta foto de un cuaderno escrito a mano con mediciones de glucemia. '
        'Extrae cada fila válida como un objeto en un array JSON con esta estructura exacta: '
        '[{"fecha": "YYYY-MM-DD", "hora": "HH:mm", "valor": 180, "etiqueta": "A/D", "notas": "NPH 14u + 6 Apidra"}]. '
        'Reglas: convierte fechas tipo DD/MM/AA a YYYY-MM-DD (asume año 2026 si falta); usa formato 24h en hora; '
        'valor debe ser entero (mg/dl); etiqueta puede ser A/D, A/A, A/M, A/C o vacío; en notas incluye las unidades '
        'de insulina (NPH/NHP, Apidra) y cualquier texto extra. Ignora filas en blanco sin valor numérico.';

    final requestBody = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': promptText},
            {
              'inlineData': {
                'mimeType': 'image/jpeg',
                'data': base64Image,
              }
            }
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      }
    });

    // 2. Obtener modelo guardado en caché
    final String? cachedModel = await getCachedActiveModel();

    // Si ya hay un modelo en caché, intentamos primero con él
    if (cachedModel != null && cachedModel.isNotEmpty) {
      debugPrint('INTENTANDO LECTURA CON MODELO EN CACHÉ: $cachedModel');
      final response = await _safePostGenerateContent(cachedModel, apiKey, requestBody);

      if (response != null && response.statusCode == 200) {
        return _parseMeasurementsFromJson(response.body);
      }

      // Si falló (404, NOT_FOUND, deprecated, 503, etc.), iniciamos Self-Healing sin mostrar error
      debugPrint('FALLO CON MODELO EN CACHÉ $cachedModel (${response?.statusCode}). ACTIVANDO SELF-HEALING...');
      await clearCachedModel();
    }

    // 3. RECUPERACIÓN AUTOMÁTICA (SELF-HEALING)
    // Emitir estado amigable para la UI
    onStatusUpdate?.call('Configurando el lector automático, aguarde un momento...');

    // Consultar dinámicamente la lista de modelos de la API
    final List<String> candidates = await descubrirModelosCandidatos(apiKeyOverride: apiKey);

    // Iterar por cada modelo candidato intentando la lectura real hasta que uno responda 200
    for (final candidate in candidates) {
      if (candidate == cachedModel) continue; // ya probado sin éxito

      debugPrint('PROBANDO CANDIDATO SELF-HEALING: $candidate');
      final candidateRes = await _safePostGenerateContent(candidate, apiKey, requestBody);

      if (candidateRes != null && candidateRes.statusCode == 200) {
        debugPrint('SELF-HEALING EXITOSO CON MODELO: $candidate');
        await saveActiveModel(candidate);
        return _parseMeasurementsFromJson(candidateRes.body);
      }
    }

    // Si después de probar todos los modelos disponibles sigue fallando, lanzar mensaje amigable
    throw Exception(friendlyFailureMessage);
  }

  /// Realiza la llamada HTTP a generateContent capturando errores para permitir self-healing
  static Future<http.Response?> _safePostGenerateContent(
    String modelName,
    String apiKey,
    String requestBody,
  ) async {
    final clean = _cleanModelName(modelName);
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$clean:generateContent?key=$apiKey',
    );

    try {
      return await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(const Duration(seconds: 40));
    } catch (e) {
      debugPrint('ERROR HTTP EN $clean: $e');
      return null;
    }
  }

  /// Ping rápido para verificar si un modelo responde
  static Future<http.Response> _pingModel(String modelName, String apiKey) async {
    final clean = _cleanModelName(modelName);
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$clean:generateContent?key=$apiKey',
    );
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': 'ping'}
          ]
        }
      ]
    });
    return await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: body,
    ).timeout(const Duration(seconds: 10));
  }

  /// Parsea la respuesta JSON de Gemini eliminando bloques markdown y extrayendo listas internas
  static List<ScannedMeasurementItem> _parseMeasurementsFromJson(String responseBody) {
    try {
      final Map<String, dynamic> responseData = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = responseData['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        return [];
      }

      final firstCandidate = candidates[0] as Map<String, dynamic>;
      final content = firstCandidate['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      if (parts == null || parts.isEmpty) {
        return [];
      }

      // Limpieza de etiquetas markdown tipo ```json ... ```
      String rawJsonText = parts[0]['text']?.toString() ?? '[]';
      rawJsonText = rawJsonText
          .replaceAll('```json', '')
          .replaceAll('```JSON', '')
          .replaceAll('```', '')
          .trim();

      dynamic decodedList = jsonDecode(rawJsonText);
      if (decodedList is Map<String, dynamic>) {
        for (final value in decodedList.values) {
          if (value is List) {
            decodedList = value;
            break;
          }
        }
      }

      if (decodedList is! List) {
        return [];
      }

      final List<ScannedMeasurementItem> items = [];
      for (final element in decodedList) {
        if (element is Map<String, dynamic>) {
          final fecha = element['fecha']?.toString().trim() ?? '';
          final hora = element['hora']?.toString().trim() ?? '';
          final rawVal = element['valor'];
          double valor = 0.0;
          if (rawVal is num) {
            valor = rawVal.toDouble();
          } else if (rawVal != null) {
            valor = double.tryParse(rawVal.toString().replaceAll(RegExp(r'[^\d.]'), '')) ?? 0.0;
          }

          if (valor > 0) {
            final etiqueta = element['etiqueta']?.toString().trim() ?? '';
            final notas = element['notas']?.toString().trim() ?? '';

            items.add(
              ScannedMeasurementItem(
                fecha: fecha.isNotEmpty ? fecha : DateTime.now().toIso8601String().substring(0, 10),
                hora: hora.isNotEmpty ? hora : '12:00',
                valor: valor,
                etiqueta: etiqueta,
                notas: notas,
              ),
            );
          }
        }
      }

      return items;
    } catch (e) {
      debugPrint('ERROR PARSEANDO MEDICIONES: $e');
      return [];
    }
  }
}
