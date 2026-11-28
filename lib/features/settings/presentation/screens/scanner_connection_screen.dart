import 'package:flutter/material.dart';
import '../../../../services/ocr_gemini_service.dart';

/// Pantalla amigable para adultos mayores: Conexión Inteligente del Escáner de Glucemia
/// Estilo Flat Design con paleta crema/blanco hueso, tarjetas redondeadas (24px) y botones grandes
class ScannerConnectionScreen extends StatefulWidget {
  const ScannerConnectionScreen({super.key});

  static const Color bgColor = Color(0xFFF7F4EE);
  static const Color cardColor = Colors.white;
  static const Color borderColor = Color(0xFFE8E2D8);
  static const Color textDark = Color(0xFF2D3748);
  static const Color textGray = Color(0xFF718096);
  static const Color pastelTeal = Color(0xFF2C7A7B);
  static const Color pastelGreenBg = Color(0xFFE8F5E9);
  static const Color pastelGreenBorder = Color(0xFFA8D5BA);
  static const Color pastelGreenText = Color(0xFF2E7D32);
  static const Color pastelRedBg = Color(0xFFFFEBEE);
  static const Color pastelRedBorder = Color(0xFFFFCDD2);
  static const Color pastelRedText = Color(0xFFC62828);
  static const Color pastelBlue = Color(0xFF7EBCE6);

  @override
  State<ScannerConnectionScreen> createState() => _ScannerConnectionScreenState();
}

class _ScannerConnectionScreenState extends State<ScannerConnectionScreen> {
  bool _isLoading = false;
  bool _isConnected = false;
  String _activeModel = '';
  String _statusMessage = 'Verificando estado del escáner...';
  final TextEditingController _apiKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkInitialStatus();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _checkInitialStatus() async {
    setState(() => _isLoading = true);
    final key = await OcrGeminiService.getApiKey();
    if (key != OcrGeminiService.defaultGeminiApiKey) {
      _apiKeyController.text = key;
    }

    final result = await OcrGeminiService.testConnection();
    if (mounted) {
      setState(() {
        _isLoading = false;
        _isConnected = result['success'] == true;
        if (_isConnected) {
          _activeModel = result['model'] ?? '';
          _statusMessage = 'Conectado automáticamente y listo para transcribir fotos de cuadernos.';
        } else {
          _statusMessage = 'El escáner no está conectado. Toca el botón verde para conectar de forma automática.';
        }
      });
    }
  }

  Future<void> _connectAutomatically() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Detectando y configurando el mejor modelo de inteligencia artificial...';
    });

    final result = await OcrGeminiService.testConnection();

    if (mounted) {
      setState(() {
        _isLoading = false;
        _isConnected = result['success'] == true;
        if (_isConnected) {
          _activeModel = result['model'] ?? '';
          _statusMessage = '¡Conexión exitosa! El escáner está listo para usar.';
        } else {
          _statusMessage = 'No se pudo conectar. Por favor comprueba tu conexión a Internet e inténtalo nuevamente.';
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                _isConnected ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isConnected ? 'Escáner conectado y operativo' : 'No se pudo conectar. Revisa tu conexión a Internet',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: _isConnected ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _saveAdvancedApiKey() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor escribe o pega una clave válida.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await OcrGeminiService.saveApiKey(key);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clave de acceso guardada correctamente.'),
          backgroundColor: Color(0xFF2C7A7B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _connectAutomatically();
    }
  }

  Future<void> _restoreDefaultApiKey() async {
    await OcrGeminiService.saveApiKey(OcrGeminiService.defaultGeminiApiKey);
    _apiKeyController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Se restauró la clave de acceso oficial.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _connectAutomatically();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ScannerConnectionScreen.bgColor,
      appBar: AppBar(
        backgroundColor: ScannerConnectionScreen.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: ScannerConnectionScreen.textDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Escáner Inteligente',
          style: TextStyle(
            color: ScannerConnectionScreen.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Banner explicativo amigable
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ScannerConnectionScreen.cardColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ScannerConnectionScreen.borderColor),
              ),
              child: const Row(
                children: [
                  ContainerDecorationIcon(
                    icon: Icons.document_scanner_rounded,
                    color: Color(0xFF2C7A7B),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Digitalización Automática',
                          style: TextStyle(
                            color: ScannerConnectionScreen.textDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'El escáner lee las fotos de tus cuadernos manuscritos y carga los valores en tu historial sin que tengas que escribirlos uno a uno.',
                          style: TextStyle(
                            color: ScannerConnectionScreen.textGray,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tarjeta de Estado Grande (Verde si listo, Roja/Naranja si desconectado)
            _buildLargeStatusCard(),
            const SizedBox(height: 24),

            // Botón grande tipo píldora de 1 solo toque para conectar / verificar
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _connectAutomatically,
                icon: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
                label: Text(
                  _isLoading ? 'Conectando...' : 'Conectar / Verificar Automáticamente',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ScannerConnectionScreen.pastelTeal,
                  elevation: 2,
                  shadowColor: ScannerConnectionScreen.pastelTeal.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 36),

            // Opciones avanzadas discretas colapsadas para familiares o técnicos
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: const Icon(Icons.tune_rounded, color: ScannerConnectionScreen.textGray, size: 22),
                title: const Text(
                  'Opciones avanzadas (Clave de acceso)',
                  style: TextStyle(
                    color: ScannerConnectionScreen.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Solo para familiares o soporte técnico',
                  style: TextStyle(
                    color: ScannerConnectionScreen.textGray,
                    fontSize: 12,
                  ),
                ),
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: ScannerConnectionScreen.cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ScannerConnectionScreen.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Clave de acceso Gemini API (Opcional)',
                          style: TextStyle(
                            color: ScannerConnectionScreen.textDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'La aplicación ya incluye una clave de acceso operativa. Si deseas usar tu propia clave de Google AI Studio, puedes ingresarla aquí.',
                          style: TextStyle(
                            color: ScannerConnectionScreen.textGray,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _apiKeyController,
                          obscureText: true,
                          style: const TextStyle(
                            color: ScannerConnectionScreen.textDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Pega una clave personalizada (opcional)',
                            hintStyle: const TextStyle(
                              color: Color(0xFFA0AEC0),
                              fontSize: 12,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF9F7F3),
                            prefixIcon: const Icon(Icons.key_rounded, size: 18, color: ScannerConnectionScreen.textGray),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: ScannerConnectionScreen.borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: ScannerConnectionScreen.borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: ScannerConnectionScreen.pastelTeal, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _saveAdvancedApiKey,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: ScannerConnectionScreen.pastelTeal),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: const Text(
                                  'Guardar Clave',
                                  style: TextStyle(
                                    color: ScannerConnectionScreen.pastelTeal,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextButton(
                                onPressed: _restoreDefaultApiKey,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: const Text(
                                  'Restablecer',
                                  style: TextStyle(
                                    color: ScannerConnectionScreen.textGray,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeStatusCard() {
    final isOk = _isConnected;

    final bgColor = isOk ? ScannerConnectionScreen.pastelGreenBg : ScannerConnectionScreen.pastelRedBg;
    final borderColor = isOk ? ScannerConnectionScreen.pastelGreenBorder : ScannerConnectionScreen.pastelRedBorder;
    final textColor = isOk ? ScannerConnectionScreen.pastelGreenText : ScannerConnectionScreen.pastelRedText;
    final icon = isOk ? Icons.check_circle_rounded : Icons.cloud_off_rounded;
    final title = isOk ? 'Escáner listo para usar' : 'Escáner desconectado';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: textColor.withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: textColor, size: 40),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _statusMessage,
            style: TextStyle(
              color: textColor.withValues(alpha: 0.85),
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          if (isOk && _activeModel.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded, size: 16, color: Color(0xFF2C7A7B)),
                  const SizedBox(width: 6),
                  Text(
                    'Modelo activo: $_activeModel',
                    style: const TextStyle(
                      color: ScannerConnectionScreen.textDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ContainerDecorationIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const ContainerDecorationIcon({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}
