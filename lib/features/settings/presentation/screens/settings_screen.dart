import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../doctors/presentation/screens/doctors_screen.dart';
import '../../../measurements/presentation/providers/glucose_provider.dart';
import '../../../onboarding/presentation/screens/onboarding_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../../screens/donacion_screen.dart';
import 'scanner_connection_screen.dart';

/// Configuración individual de cada momento de recordatorio diario
class DailyReminderConfig {
  final int id;
  final String title;
  final String subtitle;
  final String mealContext;
  final int defaultHour;
  final int defaultMinute;
  final bool defaultEnabled;

  int hour;
  int minute;
  bool enabled;

  DailyReminderConfig({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.mealContext,
    required this.defaultHour,
    required this.defaultMinute,
    required this.defaultEnabled,
  }) : hour = defaultHour,
       minute = defaultMinute,
       enabled = defaultEnabled;

  String get timeFormatted {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final hStr = h.toString().padLeft(2, '0');
    final mStr = minute.toString().padLeft(2, '0');
    return '$hStr:$mStr $period';
  }
}

/// Pantalla de configuración para la gestión de recordatorios y alarmas locales
/// Respeta estrictamente la estética Pure Dark con interruptores en Cyan (#00F0FF)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Lista de los 8 momentos completos de recordatorio con persistencia y configuración individual
  final List<DailyReminderConfig> _reminders = [
    DailyReminderConfig(
      id: 1,
      title: 'En ayunas',
      subtitle: 'Medición matutina basal al despertar',
      mealContext: 'En ayunas',
      defaultHour: 8,
      defaultMinute: 0,
      defaultEnabled: true,
    ),
    DailyReminderConfig(
      id: 2,
      title: 'Post-desayuno',
      subtitle: 'Control 2 horas después del desayuno',
      mealContext: 'Post-desayuno',
      defaultHour: 10,
      defaultMinute: 0,
      defaultEnabled: false,
    ),
    DailyReminderConfig(
      id: 3,
      title: 'Antes de comer',
      subtitle: 'Medición previa al almuerzo',
      mealContext: 'Antes de comer',
      defaultHour: 13,
      defaultMinute: 0,
      defaultEnabled: true,
    ),
    DailyReminderConfig(
      id: 4,
      title: 'Post-almuerzo',
      subtitle: 'Control 2 horas después del almuerzo',
      mealContext: 'Post-almuerzo',
      defaultHour: 15,
      defaultMinute: 0,
      defaultEnabled: false,
    ),
    DailyReminderConfig(
      id: 5,
      title: 'Antes de cenar',
      subtitle: 'Medición previa a la cena',
      mealContext: 'Antes de cenar',
      defaultHour: 20,
      defaultMinute: 30,
      defaultEnabled: false,
    ),
    DailyReminderConfig(
      id: 6,
      title: 'Post-cena',
      subtitle: 'Control 2 horas después de la cena',
      mealContext: 'Post-cena',
      defaultHour: 22,
      defaultMinute: 30,
      defaultEnabled: false,
    ),
    DailyReminderConfig(
      id: 7,
      title: 'Antes de dormir',
      subtitle: 'Prevención de episodios nocturnos de hipoglucemia',
      mealContext: 'Antes de dormir',
      defaultHour: 23,
      defaultMinute: 0,
      defaultEnabled: true,
    ),
    DailyReminderConfig(
      id: 8,
      title: 'Madrugada',
      subtitle: 'Control glucémico nocturno',
      mealContext: 'Madrugada',
      defaultHour: 3,
      defaultMinute: 0,
      defaultEnabled: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadAndScheduleReminders();
  }

  Future<void> _loadAndScheduleReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Cancelar remanentes de alarmas con IDs legacy
      await NotificationService.instance.cancelReminder(101);
      await NotificationService.instance.cancelReminder(102);
      await NotificationService.instance.cancelReminder(103);

      for (final r in _reminders) {
        final savedEnabled = prefs.getBool('reminder_${r.id}_enabled');
        final savedHour = prefs.getInt('reminder_${r.id}_hour');
        final savedMinute = prefs.getInt('reminder_${r.id}_minute');

        r.enabled = savedEnabled ?? r.defaultEnabled;
        r.hour = savedHour ?? r.defaultHour;
        r.minute = savedMinute ?? r.defaultMinute;

        if (r.enabled) {
          await NotificationService.instance.scheduleDailyReminder(
            r.hour,
            r.minute,
            r.mealContext,
            id: r.id,
          );
        }
      }
    } catch (e) {
      debugPrint("LOAD_REMINDERS_ERROR: $e");
    } finally {
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _saveReminderState(DailyReminderConfig reminder) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reminder_${reminder.id}_enabled', reminder.enabled);
      await prefs.setInt('reminder_${reminder.id}_hour', reminder.hour);
      await prefs.setInt('reminder_${reminder.id}_minute', reminder.minute);
    } catch (e) {
      debugPrint("SAVE_REMINDER_ERROR: $e");
    }
  }

  void _onToggleReminder(DailyReminderConfig reminder, bool val) {
    setState(() => reminder.enabled = val);
    _saveReminderState(reminder);
    if (val) {
      NotificationService.instance.scheduleDailyReminder(
        reminder.hour,
        reminder.minute,
        reminder.mealContext,
        id: reminder.id,
      );
      _showFeedback(
        'Recordatorio "${reminder.title}" programado a las ${reminder.timeFormatted}',
      );
    } else {
      NotificationService.instance.cancelReminder(reminder.id);
      _showFeedback('Recordatorio "${reminder.title}" desactivado');
    }
  }

  Future<void> _pickTime(DailyReminderConfig reminder) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
      helpText: 'HORARIO PARA ${reminder.title.toUpperCase()}',
      cancelText: 'CANCELAR',
      confirmText: 'GUARDAR',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryCyan,
              onPrimary: Colors.black,
              surface: AppColors.surfaceElevated,
              onSurface: AppColors.textPrimary,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: AppColors.surfaceElevated,
              hourMinuteColor: AppColors.surfaceElevated,
              hourMinuteTextColor: AppColors.primaryCyan,
              dayPeriodColor: AppColors.surfaceElevated,
              dayPeriodTextColor: AppColors.textPrimary,
              dialHandColor: AppColors.primaryCyan,
              dialBackgroundColor: AppColors.bgLightPearl,
              dialTextColor: AppColors.textPrimary,
              entryModeIconColor: AppColors.primaryCyan,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null &&
        (picked.hour != reminder.hour || picked.minute != reminder.minute)) {
      setState(() {
        reminder.hour = picked.hour;
        reminder.minute = picked.minute;
      });
      await _saveReminderState(reminder);

      if (reminder.enabled) {
        await NotificationService.instance.scheduleDailyReminder(
          reminder.hour,
          reminder.minute,
          reminder.mealContext,
          id: reminder.id,
        );
        _showFeedback(
          'Horario de "${reminder.title}" actualizado a las ${reminder.timeFormatted}',
        );
      } else {
        _showFeedback(
          'Horario guardado (${reminder.timeFormatted}). Activa el interruptor para programar la alarma.',
        );
      }
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.notifications_active,
              color: AppColors.primaryCyan,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Ajustes y Recordatorios'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          children: [
            // Sección destacada superior: Apoyar el proyecto (Donación)
            _buildSectionHeader('COLABORACIÓN Y APOYO'),
            const SizedBox(height: 8),

            Card(
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Color(0xFFFF6B6B),
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Apoyar a Gluco Control (Donar)',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Colabora voluntariamente con el mantenimiento gratuito mediante Mercado Pago',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryCyan,
                  size: 20,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DonacionScreen()),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Sección: Alarmas recurrentes diarias
            _buildSectionHeader('RECORDATORIOS DIARIOS RECURRENTES'),
            const SizedBox(height: 8),

            Card(
              child: Column(
                children: List.generate(_reminders.length, (index) {
                  final reminder = _reminders[index];
                  final isLast = index == _reminders.length - 1;
                  return Column(
                    children: [
                      _buildReminderTile(
                        reminder: reminder,
                        onChanged: (val) => _onToggleReminder(reminder, val),
                        onTimeTap: () => _pickTime(reminder),
                      ),
                      if (!isLast)
                        const Divider(color: AppColors.border, height: 1),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 24),

            // Sección: Notificaciones de emergencia
            _buildSectionHeader('ALERTAS DE EMERGENCIA Y UMBRALES'),
              const SizedBox(height: 8),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.alertMagenta.withValues(
                                alpha: 0.12,
                              ),
                            ),
                            child: const Icon(
                              Icons.health_and_safety_rounded,
                              color: AppColors.alertMagenta,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hiperglucemia Crítica',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Disparo automático al registrar > 180 mg/dL',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Cuando registres un valor de glucosa que supere el límite crítico de 180 mg/dL, el sistema emitirá de forma autónoma una notificación prioritaria de alta urgencia.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Botón para probar la notificación crítica inmediata
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await NotificationService.instance
                                .showHighGlucoseAlert(215.0);
                            _showFeedback(
                              'Alerta de prueba emitida (>180 mg/dL)',
                            );
                          },
                          icon: const Icon(
                            Icons.notification_important_rounded,
                            color: AppColors.alertMagenta,
                            size: 20,
                          ),
                          label: const Text(
                            'Probar Notificación Crítica',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AppColors.alertMagenta,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            backgroundColor: AppColors.alertMagenta.withValues(
                              alpha: 0.08,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Sección: Equipo Médico y Reportes
              _buildSectionHeader('EQUIPO MÉDICO Y REPORTES'),
              const SizedBox(height: 8),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.primaryCyan,
                      ),
                      title: const Text(
                        'Mi Perfil (Datos Personales)',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Nombre y teléfono para membrete de reportes y WhatsApp',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primaryCyan,
                        size: 20,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(color: AppColors.border, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.medical_services_outlined,
                        color: AppColors.primaryCyan,
                      ),
                      title: const Text(
                        'Mis Médicos',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Gestionar contactos de especialistas y envíos por WhatsApp',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primaryCyan,
                        size: 20,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DoctorsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Sección: Escáner Inteligente (IA)
              _buildSectionHeader('ESCÁNER INTELIGENTE (IA Y CONFIGURACIÓN)'),
              const SizedBox(height: 8),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.document_scanner_rounded,
                    color: AppColors.primaryCyan,
                  ),
                  title: const Text(
                    'Escáner Inteligente (IA y Clave de acceso)',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Configurar lector automático de cuadernos y clave de Google AI',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primaryCyan,
                    size: 20,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ScannerConnectionScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Sección: Gestión de datos
              _buildSectionHeader('GESTIÓN DE DATOS'),
              const SizedBox(height: 8),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.school_outlined,
                        color: AppColors.primaryCyan,
                      ),
                      title: const Text(
                        'Ver tutorial de bienvenida (Onboarding)',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Revisar las pantallas introductorias de Gluco Control',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const OnboardingScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(color: AppColors.border, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.cloud_download_outlined,
                        color: AppColors.primaryCyan,
                      ),
                      title: const Text(
                        'Cargar historial histórico (Seed)',
                        style: TextStyle(
                          color: AppColors.primaryCyan,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Popular la base de datos con los registros históricos de mediciones e insulina',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primaryCyan,
                        size: 20,
                      ),
                      onTap: () async {
                        final provider = Provider.of<GlucoseProvider>(
                          context,
                          listen: false,
                        );
                        await provider.loadHistoricalData();
                        if (context.mounted) {
                          _showFeedback(
                            'Historial de registros cargado con éxito',
                          );
                        }
                      },
                    ),
                    const Divider(color: AppColors.border, height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.alertMagenta,
                      ),
                      title: const Text(
                        'Borrar todos los registros',
                        style: TextStyle(
                          color: AppColors.alertMagenta,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Eliminar permanentemente todo el historial de mediciones',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.alertMagenta,
                        size: 20,
                      ),
                      onTap: () => _showClearDataConfirmationDialog(context),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}

  void _showClearDataConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white.withValues(alpha: 0.95),
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.90),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Ícono de advertencia/papelera centrado dentro de un círculo tenue (width 64, height 64, margin bottom 20px)
                Container(
                  width: 64,
                  height: 64,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFF007F).withValues(alpha: 0.12),
                    border: Border.all(
                      color: const Color(0xFFFF007F).withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFFF007F),
                    size: 32,
                  ),
                ),

                // Título centrado
                const Text(
                  '¿Eliminar todo el historial?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),

                // Descripción centrada
                const Text(
                  'Esta acción no se puede deshacer. Se eliminarán permanentemente todas las mediciones registradas en el dispositivo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 28),

                // Fila de botones de acción
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Botón Cancelar: TextButton solo texto, sin fondo ni recuadro, color texto gris/blanco, fontWeight bold
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        elevation: 0,
                        shape: const RoundedRectangleBorder(
                          side: BorderSide.none,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 12),

                    // Botón Acción (Eliminar): Fondo Magenta (#FF007F), borderRadius de 16px, padding de 12px, color texto blanco, fontWeight bold
                    ElevatedButton(
                      onPressed: () async {
                        final provider = Provider.of<GlucoseProvider>(
                          context,
                          listen: false,
                        );
                        await provider.clearAllData();
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                        if (context.mounted) {
                          _showFeedback(
                            'Todos los registros han sido eliminados',
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF007F),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      child: const Text('Eliminar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildReminderTile({
    required DailyReminderConfig reminder,
    required ValueChanged<bool> onChanged,
    required VoidCallback onTimeTap,
  }) {
    return SwitchListTile(
      value: reminder.enabled,
      activeThumbColor:
          AppColors.primaryCyan, // Switchers en Cyan según requerimiento
      activeTrackColor: AppColors.primaryCyan.withValues(alpha: 0.3),
      inactiveThumbColor: AppColors.textSecondary,
      inactiveTrackColor: AppColors.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Row(
        children: [
          Expanded(
            child: Text(
              reminder.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTimeTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: reminder.enabled
                        ? AppColors.primaryCyan.withValues(alpha: 0.6)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_calendar_rounded,
                      size: 12,
                      color: reminder.enabled
                          ? AppColors.primaryCyan
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      reminder.timeFormatted,
                      style: TextStyle(
                        color: reminder.enabled
                            ? AppColors.primaryCyan
                            : AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Text(
          reminder.subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ),
      onChanged: onChanged,
    );
  }
}
