import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Constante editable del alias de Mercado Pago para donaciones y aportes voluntarios
const String kAliasMercadoPago = 'it.soluciones.mp';

/// Pantalla limpia y amigable para donaciones voluntarias vía Mercado Pago
/// Estilo Flat Design con paleta pastel, bordes redondeados (24px) y botones grandes
class DonacionScreen extends StatelessWidget {
  const DonacionScreen({super.key});

  static const Color bgColor = Color(0xFFF7F4EE); // Blanco hueso / crema suave
  static const Color cardColor = Colors.white;
  static const Color borderColor = Color(0xFFE8E2D8);
  static const Color textDark = Color(0xFF2D3748);
  static const Color textGray = Color(0xFF718096);
  static const Color mpBlue = Color(
    0xFF009EE3,
  ); // Celeste oficial de Mercado Pago
  static const Color heartColor = Color(0xFFFF6B6B);

  Future<void> _copyAlias(
    BuildContext context, {
    bool showSnackBar = true,
  }) async {
    await Clipboard.setData(const ClipboardData(text: kAliasMercadoPago));
    if (context.mounted && showSnackBar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text(
                "Alias '$kAliasMercadoPago' copiado al portapapeles",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
          backgroundColor: Color(0xFF2C7A7B),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _handleDonateMercadoPago(BuildContext context) async {
    // 1. Copiar automáticamente el alias al portapapeles
    await _copyAlias(context, showSnackBar: false);

    // 2. Mostrar SnackBar instructivo
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.content_paste_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Alias '$kAliasMercadoPago' copiado. Pegalo en Transferir dentro de Mercado Pago.",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: mpBlue,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 4),
        ),
      );
    }

    // 3. Abrir la app de Mercado Pago directamente o fallback a web externa
    final Uri mpAppUri = Uri.parse('mercadopago://home');
    final Uri mpWebUri = Uri.parse('https://www.mercadopago.com.ar/');

    try {
      final bool launched = await launchUrl(
        mpAppUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(mpWebUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // Si falla abrir el esquema nativo, abrir fallback web
      await launchUrl(mpWebUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: textDark,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Apoyar el Proyecto',
          style: TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),

              // Encabezado visual: Ícono circular amigable
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: heartColor.withValues(alpha: 0.12),
                  border: Border.all(
                    color: heartColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: heartColor,
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),

              // Título principal
              const Text(
                '¡Gracias por usar Gluco Control!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textDark,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),

              // Mensaje motivador claro y cercano
              const Text(
                'Esta aplicación es 100% gratuita y sin publicidad. Si te ayuda en tu control diario y querés colaborar con su desarrollo y mantenimiento, cualquier aporte voluntario es bienvenido.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textGray,
                  fontSize: 14,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),

              // Tarjeta del Alias con diseño Flat y bordes de 24px
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderColor, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: mpBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 14,
                                color: mpBlue,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'MERCADO PAGO',
                                style: TextStyle(
                                  color: mpBlue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'ALIAS PARA TRANSFERIR',
                      style: TextStyle(
                        color: textGray,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Alias grande y legible
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F7F3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SelectableText(
                            kAliasMercadoPago,
                            style: TextStyle(
                              color: textDark,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(width: 14),
                          IconButton(
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: textDark,
                              size: 20,
                            ),
                            tooltip: 'Copiar alias',
                            onPressed: () => _copyAlias(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Botón pequeño copiar
                    SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: () => _copyAlias(context),
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 15,
                          color: textDark,
                        ),
                        label: const Text(
                          'Copiar Alias',
                          style: TextStyle(
                            color: textDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: borderColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Botón Principal: Cápsula 24px, color celeste Mercado Pago (#009EE3) con texto blanco
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _handleDonateMercadoPago(context),
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  label: const Text(
                    'Donar por Mercado Pago',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mpBlue,
                    elevation: 2,
                    shadowColor: mpBlue.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botón Secundario: Texto simple "Volver"
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Volver',
                    style: TextStyle(
                      color: textGray,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
