import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/dashboard/dashboard_screen.dart';

class TerminosScreen extends StatefulWidget {
  final bool soloLectura;

  const TerminosScreen({
    super.key,
    this.soloLectura = false,
  });

  @override
  State<TerminosScreen> createState() => _TerminosScreenState();
}

class _TerminosScreenState extends State<TerminosScreen> {
  static const Color _bgColor = Color(0xFFFCFBF7);
  static const Color _cardColor = Colors.white;
  static const Color _borderColor = Color(0xFFE8E2D8);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textBody = Color(0xFF334155);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _turquoise = Color(0xFF2C7A7B);

  bool _aceptado = false;
  bool _guardando = false;
  String? _fechaAceptacionFormateada;

  @override
  void initState() {
    super.initState();
    if (widget.soloLectura) {
      _cargarFechaAceptacion();
    }
  }

  Future<void> _cargarFechaAceptacion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final iso = prefs.getString('terminos_aceptados_fecha');
      if (iso != null && iso.isNotEmpty) {
        final dt = DateTime.tryParse(iso);
        if (dt != null && mounted) {
          final local = dt.toLocal();
          final dd = local.day.toString().padLeft(2, '0');
          final mm = local.month.toString().padLeft(2, '0');
          final yyyy = local.year.toString();
          final hh = local.hour.toString().padLeft(2, '0');
          final min = local.minute.toString().padLeft(2, '0');
          setState(() {
            _fechaAceptacionFormateada = '$dd/$mm/$yyyy $hh:$min';
          });
        }
      }
    } catch (e) {
      debugPrint('Error leyendo fecha de aceptación de términos: $e');
    }
  }

  Future<void> _aceptarYContinuar() async {
    if (!_aceptado || _guardando) return;

    setState(() => _guardando = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('terminos_aceptados', true);
      await prefs.setString(
        'terminos_aceptados_fecha',
        DateTime.now().toIso8601String(),
      );
    } catch (e) {
      debugPrint('Error guardando aceptación de términos: $e');
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const DashboardScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: widget.soloLectura,
        leading: widget.soloLectura
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: _textDark,
                ),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: const Text(
          'Términos y Descargo Médico',
          style: TextStyle(
            color: _textDark,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Encabezado visual
                    _buildHeaderCard(),
                    const SizedBox(height: 16),

                    // Introducción
                    _buildSectionCard(
                      title:
                          'TÉRMINOS DE USO, DESCARGO MÉDICO Y POLÍTICA DE PRIVACIDAD — GLUCO CONTROL',
                      subtitle:
                          'Última actualización: Noviembre de 2026\nDesarrollador: Base Digital',
                      paragraphs: const [
                        'Al instalar, abrir o utilizar la aplicación Gluco Control (en adelante, "la Aplicación"), el usuario declara haber leído, comprendido y aceptado íntegramente los presentes términos. Si no está de acuerdo con alguna de estas condiciones, debe abstenerse de utilizar la Aplicación y desinstalarla de su dispositivo.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 1
                    _buildSectionCard(
                      title:
                          '1. Descargo de Responsabilidad Médica (NO es un dispositivo médico)',
                      paragraphs: const [
                        '• Uso exclusivamente informativo y de registro: Gluco Control es una herramienta personal de anotación y organización de registros de glucemia. No es un dispositivo médico, no está certificada por autoridades sanitarias (como ANMAT, FDA u organismos equivalentes) y no está diseñada para diagnosticar, tratar, curar ni prevenir ninguna enfermedad.',
                        '• No reemplaza al profesional de la salud: La información, gráficos, promedios, umbrales de alerta o reportes en PDF generados por la Aplicación nunca sustituyen el criterio, diagnóstico ni las indicaciones de un médico o especialista. Ante cualquier síntoma, emergencia o duda sobre su tratamiento o dosis de insulina/medicación, el usuario debe consultar inmediatamente a un profesional de la salud o acudir a un servicio de emergencias.',
                        '• Decisiones bajo exclusiva responsabilidad del usuario: El desarrollador (Base Digital) no asume responsabilidad alguna por decisiones médicas, cambios en la medicación, dosis administradas o consecuencias sobre la salud derivadas del uso o interpretación de los datos cargados en la Aplicación.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 2
                    _buildSectionCard(
                      title:
                          '2. Uso del Escáner Inteligente (Inteligencia Artificial / OCR)',
                      paragraphs: const [
                        '• La función de escaneo de cuadernos o imágenes mediante Inteligencia Artificial es una herramienta de asistencia automática que puede cometer errores de lectura (números mal interpretados, fechas incorrectas o valores omitidos).',
                        '• Es obligación exclusiva del usuario revisar, verificar y corregir manualmente cada dato extraído antes de guardarlo en su historial o enviarlo a su médico. Base Digital no se responsabiliza por errores de transcripción generados por servicios de IA de terceros.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 3
                    _buildSectionCard(
                      title: '3. Recordatorios y Alarmas',
                      paragraphs: const [
                        '• Los recordatorios diarios dependen del sistema operativo del teléfono (Android), configuraciones de ahorro de batería, permisos de notificaciones y estado del dispositivo.',
                        '• Base Digital no garantiza que las alarmas o notificaciones suenen siempre a horario o sin interrupciones. El usuario no debe depender exclusivamente de la Aplicación para recordar mediciones críticas o la toma de medicación.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 4
                    _buildSectionCard(
                      title:
                          '4. Exclusión de Garantías y Limitación de Responsabilidad',
                      paragraphs: const [
                        '• Software "tal cual" (AS IS): La Aplicación es gratuita y se ofrece "tal cual" y "según disponibilidad", sin garantías explícitas ni implícitas de funcionamiento ininterrumpido, ausencia de errores o compatibilidad con todos los dispositivos.',
                        '• Pérdida de datos: Todos los registros se almacenan únicamente de forma local en el teléfono del usuario. Base Digital no realiza copias de seguridad en la nube ni puede recuperar datos en caso de desinstalación, rotura, robo, formateo del celular o fallos del sistema.',
                        '• Límite de responsabilidad: En la máxima medida permitida por la legislación vigente en la República Argentina, Base Digital no será responsable por daños directos, indirectos, incidentales, especiales o consecuentes (incluyendo daños a la salud o pérdida de datos) que surjan del uso o la imposibilidad de usar la Aplicación.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 5
                    _buildSectionCard(
                      title: '5. Política de Privacidad y Protección de Datos',
                      paragraphs: const [
                        '• Almacenamiento 100% local: Gluco Control no posee servidores propios ni recopila, almacena, vende o comparte los datos personales o de salud del usuario (nombre, teléfono, mediciones, médicos). Toda la información permanece exclusivamente en el dispositivo del usuario.',
                        '• Servicios de terceros activados por el usuario:\n  - Escáner IA: Si el usuario configura su propia clave (API Key) de Google AI y utiliza el escáner, las fotografías tomadas se envían directamente a los servidores de Google para su procesamiento, quedando sujetas a las políticas de privacidad de Google.\n  - Envío de reportes: Cuando el usuario genera un PDF y elige compartirlo por WhatsApp u otra aplicación, la transmisión y resguardo de ese archivo pasan a ser responsabilidad exclusiva del usuario y de la plataforma elegida.\n  - Actualizaciones: La Aplicación consulta periódicamente un repositorio público en GitHub únicamente para verificar si existe una versión más nueva disponible, sin enviar datos personales ni médicos del usuario.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 6
                    _buildSectionCard(
                      title: '6. Donaciones Voluntarias',
                      paragraphs: const [
                        '• Gluco Control es de uso gratuito. Las colaboraciones económicas realizadas mediante Mercado Pago son 100% voluntarias, no reembolsables y constituyen un apoyo al mantenimiento del proyecto. Realizar una donación no genera relación contractual, obligación de soporte técnico dedicado ni garantías adicionales sobre el software.',
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Sección 7
                    _buildSectionCard(
                      title: '7. Modificaciones',
                      paragraphs: const [
                        '• Base Digital se reserva el derecho de actualizar o modificar estos términos en futuras versiones de la Aplicación. El uso continuado tras una actualización implica la aceptación de los nuevos términos.',
                      ],
                    ),

                    if (widget.soloLectura &&
                        _fechaAceptacionFormateada != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _turquoise.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _turquoise.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              color: _turquoise,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Términos aceptados el $_fechaAceptacionFormateada',
                                style: const TextStyle(
                                  color: _textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Pie fijo en Modo Aceptación Obligatoria
            if (!widget.soloLectura) _buildAcceptanceFooter(),
          ],
        ),
      ),
    );

    if (!widget.soloLectura) {
      return PopScope(
        canPop: false,
        child: scaffold,
      );
    }

    return scaffold;
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _turquoise.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: _turquoise,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Términos y Descargo Médico',
                  style: TextStyle(
                    color: _textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Información legal importante antes de utilizar Gluco Control.',
                  style: TextStyle(
                    color: _textMuted,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    String? subtitle,
    required List<String> paragraphs,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _textDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: _textMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...List.generate(paragraphs.length, (index) {
            final isLast = index == paragraphs.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Text(
                paragraphs[index],
                style: const TextStyle(
                  color: _textBody,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAcceptanceFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        color: _cardColor,
        border: const Border(
          top: BorderSide(color: _borderColor, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CheckboxListTile(
            value: _aceptado,
            onChanged: _guardando
                ? null
                : (val) => setState(() => _aceptado = val ?? false),
            activeColor: _turquoise,
            checkColor: Colors.white,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'He leído y acepto los Términos de Uso, el Descargo Médico y la Política de Privacidad.',
              style: TextStyle(
                color: _textDark,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: (_aceptado && !_guardando) ? _aceptarYContinuar : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _turquoise,
                disabledBackgroundColor: _turquoise.withValues(alpha: 0.35),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: _guardando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Aceptar y Continuar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
