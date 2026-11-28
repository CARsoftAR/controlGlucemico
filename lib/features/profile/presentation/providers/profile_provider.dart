import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/models/user_profile.dart';

/// Proveedor de estado para persistir los datos personales del paciente mediante SharedPreferences
class ProfileProvider extends ChangeNotifier {
  static const String keyProfileName = 'user_profile_name';
  static const String keyProfilePhone = 'user_profile_phone';
  // Claves legacy para retrocompatibilidad total
  static const String _legacyKeyFullName = 'patient_full_name';
  static const String _legacyKeyPhone = 'patient_phone';

  UserProfile _profile = const UserProfile();
  bool _isLoading = true;

  UserProfile get profile => _profile;
  String get fullName => _profile.fullName;
  String get phone => _profile.phone;
  bool get isLoading => _isLoading;
  bool get hasName => _profile.fullName.trim().isNotEmpty;

  /// Carga y rehidratación de datos desde SharedPreferences en el arranque
  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(keyProfileName) ??
          prefs.getString(_legacyKeyFullName) ??
          '';
      final phone = prefs.getString(keyProfilePhone) ??
          prefs.getString(_legacyKeyPhone) ??
          '';

      _profile = UserProfile(fullName: name.trim(), phone: phone.trim());
      debugPrint('PERFIL REHIDRATADO: name="${_profile.fullName}", phone="${_profile.phone}"');
    } catch (e) {
      debugPrint('ERROR AL CARGAR PERFIL: $e');
      _profile = const UserProfile();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Guarda y persiste los datos del paciente en disco con await antes de actualizar memoria
  Future<void> saveProfile({
    required String fullName,
    required String phone,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();

    try {
      final prefs = await SharedPreferences.getInstance();
      // Escritura en disco con await garantizado antes de actualizar el estado en memoria
      await prefs.setString(keyProfileName, cleanName);
      await prefs.setString(keyProfilePhone, cleanPhone);
      // Persistir también en claves legacy para máxima seguridad
      await prefs.setString(_legacyKeyFullName, cleanName);
      await prefs.setString(_legacyKeyPhone, cleanPhone);
      debugPrint('PERFIL GUARDADO EN DISCO CON ÉXITO: "$cleanName" - "$cleanPhone"');
    } catch (e) {
      debugPrint('ERROR CRÍTICO AL GUARDAR PERFIL EN DISCO: $e');
      rethrow;
    }

    _profile = UserProfile(
      fullName: cleanName,
      phone: cleanPhone,
    );
    notifyListeners();
  }
}
