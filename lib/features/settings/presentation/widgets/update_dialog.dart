import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../services/update_service.dart';

class UpdateDialog extends StatefulWidget {
  final UpdateInfo updateInfo;

  const UpdateDialog({super.key, required this.updateInfo});

  static Future<void> show(BuildContext context, UpdateInfo updateInfo) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(updateInfo: updateInfo),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String _statusText = '';
  bool _isError = false;
  File? _downloadedFile;

  Future<void> _triggerInstall(File file) async {
    setState(() {
      _isError = false;
      _statusText = 'Abriendo instalador de Android...';
    });

    final result = await UpdateService.installApk(file);
    if (!mounted) return;

    if (result == 'OK') {
      setState(() {
        _isError = false;
        _statusText = 'Instalador abierto. Seguí los pasos en pantalla.';
      });
    } else if (result == 'NEEDS_PERMISSION') {
      setState(() {
        _isError = false;
        _statusText =
            "Activá 'Permitir desde esta fuente' y volvé a tocar Instalar.";
      });
    } else {
      setState(() {
        _isError = true;
        _statusText = 'Error al instalar: $result';
      });
    }
  }

  Future<void> _startDownload() async {
    setState(() {
      _isDownloading = true;
      _isError = false;
      _progress = 0.0;
      _statusText = 'Descargando actualización...';
    });

    final file = await UpdateService.downloadApk(
      widget.updateInfo.downloadUrl,
      onProgress: (p) {
        if (mounted) {
          setState(() {
            _progress = p;
            _statusText = 'Descargando: ${(p * 100).toStringAsFixed(0)}%';
          });
        }
      },
    );

    if (mounted) {
      if (file != null) {
        setState(() {
          _downloadedFile = file;
          _isDownloading = false;
          _progress = 1.0;
        });
        await _triggerInstall(file);
      } else {
        setState(() {
          _isDownloading = false;
          _isError = true;
          _statusText = 'Error al descargar la actualización. Intentá nuevamente.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primaryCyan.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: AppColors.primaryCyan,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '¡Nueva Versión Disponible!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Versión ${widget.updateInfo.latestVersion} (Actual: ${widget.updateInfo.currentVersion})',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgLightPearl,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              constraints: const BoxConstraints(maxHeight: 120),
              child: SingleChildScrollView(
                child: Text(
                  widget.updateInfo.releaseNotes.isNotEmpty
                      ? widget.updateInfo.releaseNotes
                      : 'Esta versión incluye mejoras de estabilidad y nuevas funciones para tu control glucémico.',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_isDownloading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryCyan,
                  ),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_statusText.isNotEmpty) ...[
              Text(
                _statusText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isError
                      ? const Color(0xFFE53E3E)
                      : AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                if (!_isDownloading)
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Más tarde',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                if (!_isDownloading) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isDownloading
                        ? null
                        : (_downloadedFile != null
                            ? () => _triggerInstall(_downloadedFile!)
                            : _startDownload),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryCyan,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _downloadedFile != null ? 'Instalar' : 'Actualizar ahora',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
