import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/glucose_measurement.dart';
import '../../core/theme/theme.dart';
import '../doctors/presentation/screens/doctors_screen.dart';
import '../doctors/presentation/widgets/send_report_modal.dart';
import '../history/presentation/screens/history_metrics_screen.dart';
import '../measurements/presentation/providers/glucose_provider.dart';
import '../measurements/presentation/screens/add_measurement_screen.dart';
import '../profile/presentation/screens/profile_screen.dart';
import '../settings/presentation/screens/settings_screen.dart';
import '../settings/presentation/widgets/update_dialog.dart';
import '../../services/update_service.dart';
import '../../screens/donacion_screen.dart';
import 'presentation/widgets/glucose_chart_widget.dart';

/// Pantalla principal de Monitoreo y Dashboard de Glucosa
/// Estructura limpia y enfocada en métricas resumidas, gráfico interactivo y acceso al historial completo
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdatesSilently();
    });
  }

  Future<void> _checkForUpdatesSilently() async {
    try {
      final updateInfo = await UpdateService.checkForUpdate();
      if (mounted && updateInfo != null && updateInfo.hasUpdate) {
        UpdateDialog.show(context, updateInfo);
      }
    } catch (e) {
      debugPrint("SILENT_UPDATE_CHECK_ERROR: $e");
    }
  }

  /// Navega a la pantalla de registro de medición
  Future<void> _handleRegisterMeasurement(BuildContext context) async {
    await Navigator.of(context).push<GlucoseMeasurement>(
      MaterialPageRoute(
        builder: (context) => const AddMeasurementScreen(),
      ),
    );
  }

  /// Navega a la pantalla de historial y métricas
  void _navigateToHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const HistoryMetricsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Consumo reactivo del gestor de estado GlucoseProvider
    final glucoseProvider = context.watch<GlucoseProvider>();
    final measurements = glucoseProvider.measurements;
    final lastMeasurement = glucoseProvider.lastMeasurement;
    final double averageGlucose = glucoseProvider.averageGlucose;
    final int inRangePercentage = glucoseProvider.inRangePercentage;

    return Container(
      // Fondo con Degradé Lineal suave y limpio
      decoration: const BoxDecoration(
        gradient: AppColors.backgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: false,
        appBar: _buildMinimalistAppBar(context),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tarjetas de métricas principales con efecto Glassmorphism
              _buildMetricsOverview(lastMeasurement, averageGlucose, inRangePercentage),
              const SizedBox(height: 20),

              // 2. Gráfico interactivo de tendencia con recorte estricto antidesbordamiento
              const GlucoseChartWidget(),
              const SizedBox(height: 24),

              // 3. Tarjeta de Acceso Directo al Historial y Métricas Completo (Dashboard limpio)
              _buildHistoryAccessCard(context, measurements.length),
              const SizedBox(height: 16),

              // 4. Tarjeta para compartir Reporte Médico en PDF vía WhatsApp
              _buildShareReportCard(context, measurements),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomDockContainer(context),
      ),
    );
  }

  /// AppBar limpia con título en Expanded y botón estilizado de nuevo registro
  PreferredSizeWidget _buildMinimalistAppBar(BuildContext context) {
    return AppBar(
      titleSpacing: 16,
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryCyan,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryCyan.withValues(alpha: 0.7),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'GLUCO CONTROL',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Monitoreo Continuo Diario',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _buildHeaderAddButton(context),
        ],
      ),
    );
  }

  /// Botón estilizado tipo cápsula para registrar nueva medición en la cabecera
  Widget _buildHeaderAddButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleRegisterMeasurement(context),
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF00A8B5),
                Color(0xFF00838F),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0098A6).withValues(alpha: 0.30),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 19,
              ),
              SizedBox(width: 5),
              Text(
                'Registrar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Contenedor de la barra inferior con fondo sólido que aísla el scroll del dock flotante
  Widget _buildBottomDockContainer(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F7FA), // Mismo fondo sólido que la base de la pantalla
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _buildFloatingDock(context),
        ),
      ),
    );
  }

  /// Panel Flotante Inferior (Floating Dock) con cápsula redondeada, sombra suave y accesos principales
  Widget _buildFloatingDock(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white, // Fondo blanco 100% opaco para evitar transparencias
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 18,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppColors.primaryCyan.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildDockItem(
            context: context,
            icon: Icons.person_outline_rounded,
            label: 'Perfil',
            tooltip: 'Mi Perfil',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          _buildDockItem(
            context: context,
            icon: Icons.medical_services_outlined,
            label: 'Médicos',
            tooltip: 'Mis Médicos',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DoctorsScreen()),
              );
            },
          ),
          _buildDockItem(
            context: context,
            icon: Icons.analytics_outlined,
            label: 'Historial',
            tooltip: 'Historial y Métricas',
            onTap: () => _navigateToHistory(context),
          ),
          _buildDockItem(
            context: context,
            icon: Icons.favorite_rounded,
            label: 'Donar',
            tooltip: 'Apoyar a Gluco Control',
            iconColor: const Color(0xFFFF6B6B),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DonacionScreen()),
              );
            },
          ),
          _buildDockItem(
            context: context,
            icon: Icons.settings_outlined,
            label: 'Ajustes',
            tooltip: 'Ajustes y Configuración',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Elemento individual del Floating Dock
  Widget _buildDockItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String tooltip,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 6.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: iconColor ?? AppColors.primaryCyan,
                  size: 22,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tarjetas de métricas rápidas con efecto Glassmorphism (BackdropFilter + Borde 1.5px)
  Widget _buildMetricsOverview(
      GlucoseMeasurement? last, double averageGlucose, int inRangePercentage) {
    return Row(
      children: [
        // Tarjeta: Último Registro (Glassmorphism)
        Expanded(
          child: GlassContainer(
            padding: const EdgeInsets.all(16.0),
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ÚLTIMO REGISTRO',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      last != null ? last.value.toStringAsFixed(0) : '--',
                      style: TextStyle(
                        color: (last != null && last.isHigh)
                            ? AppColors.alertMagenta
                            : AppColors.primaryCyan,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'mg/dL',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  last != null ? last.context : 'Sin datos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Tarjeta: Promedio Diario (Glassmorphism)
        Expanded(
          child: GlassContainer(
            padding: const EdgeInsets.all(16.0),
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PROMEDIO DIARIO',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      averageGlucose.toStringAsFixed(0),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'mg/dL',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'En Rango: $inRangePercentage%',
                  style: const TextStyle(
                    color: AppColors.successGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Tarjeta de acceso directo al Historial y Métricas completas
  Widget _buildHistoryAccessCard(BuildContext context, int totalCount) {
    return InkWell(
      onTap: () => _navigateToHistory(context),
      borderRadius: BorderRadius.circular(20),
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryCyan.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.history_edu_rounded,
                    color: AppColors.primaryCyan,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Historial y Métricas',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$totalCount registros almacenados',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.primaryCyan,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(color: Color(0x1F0F172A), height: 1),
            const SizedBox(height: 12),
            const Text(
              'Consulta registros agrupados por fecha, distribuciones porcentuales en rango glucémico y filtros avanzados por día, semana o intervalo personalizado.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primaryCyan.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune_rounded, size: 14, color: AppColors.primaryCyan),
                      SizedBox(width: 6),
                      Text(
                        'Filtros día / semana',
                        style: TextStyle(
                          color: AppColors.primaryCyan,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.successGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.pie_chart_outline_rounded, size: 14, color: AppColors.successGreen),
                      SizedBox(width: 6),
                      Text(
                        'Gráfico circular',
                        style: TextStyle(
                          color: AppColors.successGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Tarjeta para compartir Reporte Médico en PDF vía WhatsApp
  Widget _buildShareReportCard(BuildContext context, List<GlucoseMeasurement> measurements) {
    return InkWell(
      onTap: () => SendReportModal.show(context, measurements: measurements),
      borderRadius: BorderRadius.circular(20),
      child: GlassContainer(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                color: Color(0xFF1E7E44),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Compartir Reporte Médico',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Envía el PDF y resumen clínico a tu especialista vía WhatsApp',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Color(0xFF1E7E44),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
