import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/theme.dart';
import '../../../../services/ocr_gemini_service.dart';
import '../providers/glucose_provider.dart';

/// Pantalla para revisar, editar y confirmar los registros detectados por Gemini Vision antes de guardarlos
class RevisarEscaneoScreen extends StatefulWidget {
  final List<ScannedMeasurementItem> initialItems;

  const RevisarEscaneoScreen({
    super.key,
    required this.initialItems,
  });

  @override
  State<RevisarEscaneoScreen> createState() => _RevisarEscaneoScreenState();
}

class _RevisarEscaneoScreenState extends State<RevisarEscaneoScreen> {
  late List<ScannedMeasurementItem> _items;

  static const Color pastelBlue = Color(0xFF7EBCE6);
  static const Color pastelGreen = Color(0xFFA8D5BA);
  static const Color pastelCoral = Color(0xFFFFB5A7);
  static const Color pastelAmber = Color(0xFFFFD166);
  static const Color textDark = Color(0xFF2D3748);
  static const Color textGray = Color(0xFF718096);

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.initialItems);
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registro descartado'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editItem(int index) async {
    final item = _items[index];
    final valorCtrl = TextEditingController(text: item.valor.toStringAsFixed(0));
    final fechaCtrl = TextEditingController(text: item.fecha);
    final horaCtrl = TextEditingController(text: item.hora);
    final notasCtrl = TextEditingController(text: item.notas);
    String selectedEtiqueta = item.etiqueta.isNotEmpty ? item.etiqueta.toUpperCase() : 'A/D';

    final etiquetas = ['A/D', 'P/D', 'A/A', 'P/A', 'A/M', 'A/C', 'P/C', 'A/Dormir', ''];

    if (!etiquetas.contains(selectedEtiqueta)) {
      etiquetas.insert(0, selectedEtiqueta);
    }

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text(
                'Editar Medición',
                style: TextStyle(color: textDark, fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: valorCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Valor de Glucosa (mg/dL)',
                        suffixText: 'mg/dL',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: fechaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Fecha (YYYY-MM-DD)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: horaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Hora (HH:mm)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedEtiqueta,
                      decoration: const InputDecoration(
                        labelText: 'Etiqueta / Momento',
                        border: OutlineInputBorder(),
                      ),
                      items: etiquetas.map((e) {
                        return DropdownMenuItem(
                          value: e,
                          child: Text(e.isEmpty ? 'Sin etiqueta' : e),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedEtiqueta = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notasCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Notas / Insulina',
                        hintText: 'Ej. NPH 14u + 6 Apidra',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancelar', style: TextStyle(color: textGray)),
                ),
                ElevatedButton(
                  onPressed: () {
                    final double? val = double.tryParse(valorCtrl.text.trim());
                    if (val == null || val <= 0) return;
                    Navigator.of(ctx).pop(true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pastelBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      setState(() {
        item.valor = double.tryParse(valorCtrl.text.trim()) ?? item.valor;
        item.fecha = fechaCtrl.text.trim();
        item.hora = horaCtrl.text.trim();
        item.etiqueta = selectedEtiqueta;
        item.notas = notasCtrl.text.trim();
      });
    }
  }

  Future<void> _confirmAndImport() async {
    if (_items.isEmpty) return;

    final provider = context.read<GlucoseProvider>();
    final currentList = provider.measurements;

    // Conjunto de claves para prevención de duplicados exactos (fecha y hora)
    final Set<String> existingKeys = currentList.map((m) {
      final d = DateFormat('yyyy-MM-dd').format(m.timestamp);
      final t = DateFormat('HH:mm').format(m.timestamp);
      return '$d $t';
    }).toSet();

    int insertedCount = 0;
    int duplicatesSkipped = 0;

    for (final item in _items) {
      final key = '${item.fecha} ${item.hora}';
      if (existingKeys.contains(key)) {
        duplicatesSkipped++;
      } else {
        existingKeys.add(key);
        final measurement = item.toGlucoseMeasurement();
        await provider.addMeasurement(measurement);
        insertedCount++;
      }
    }

    if (mounted) {
      final String msg = duplicatesSkipped > 0
          ? 'Se importaron $insertedCount registros nuevos ($duplicatesSkipped duplicados omitidos)'
          : 'Se importaron $insertedCount registros nuevos al historial';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2C7A7B),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );

      // Regresar al Dashboard o Historial
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.backgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textDark),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          title: const Text(
            'Revisar Escaneo',
            style: TextStyle(
              color: textDark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Banner explicativo
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: pastelBlue, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Gemini detectó ${_items.length} mediciones. Toca cualquier fila para editarla o la papelera para descartar.',
                          style: const TextStyle(color: textGray, fontSize: 12, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Lista de registros
              Expanded(
                child: _items.isEmpty
                    ? const Center(
                        child: Text(
                          'No quedan registros para importar.',
                          style: TextStyle(color: textGray, fontSize: 14),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, index) {
                          final item = _items[index];
                          final isHigh = item.isHigh;
                          final isLow = item.isLow;
                          final statusColor = isHigh
                              ? pastelCoral
                              : isLow
                                  ? pastelAmber
                                  : pastelGreen;

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _editItem(index),
                                borderRadius: BorderRadius.circular(18),
                                child: Padding(
                                  padding: const EdgeInsets.all(14.0),
                                  child: Row(
                                    children: [
                                      // Badge de Valor
                                      Container(
                                        width: 60,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: statusColor.withValues(alpha: 0.20),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              item.valor.toStringAsFixed(0),
                                              style: TextStyle(
                                                color: isHigh
                                                    ? const Color(0xFFC53030)
                                                    : isLow
                                                        ? const Color(0xFFD69E2E)
                                                        : const Color(0xFF2F855A),
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const Text(
                                              'mg/dL',
                                              style: TextStyle(
                                                fontSize: 9,
                                                color: textGray,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 14),

                                      // Datos: Fecha, Hora, Etiqueta y Notas
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  '${item.fecha} • ${item.hora}',
                                                  style: const TextStyle(
                                                    color: textDark,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                if (item.etiqueta.isNotEmpty) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFEDF2F7),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      item.etiqueta,
                                                      style: const TextStyle(
                                                        color: Color(0xFF4A5568),
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            if (item.notas.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                item.notas,
                                                style: const TextStyle(
                                                  color: textGray,
                                                  fontSize: 12,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),

                                      // Acciones: Editar y Papelera
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, size: 20, color: textGray),
                                        onPressed: () => _editItem(index),
                                        tooltip: 'Editar fila',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded,
                                            size: 20, color: Color(0xFFE53E3E)),
                                        onPressed: () => _removeItem(index),
                                        tooltip: 'Eliminar fila',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Botón inferior fijo
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _items.isEmpty ? null : _confirmAndImport,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C7A7B),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'Confirmar e Importar (${_items.length} registros)',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
