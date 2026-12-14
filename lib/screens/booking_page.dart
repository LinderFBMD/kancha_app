import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/slot_utils.dart';
import '../data/database_helper.dart';
import '../models/court.dart';
import '../models/field.dart';
import '../models/reservation.dart';
import '../state/app_state.dart';
import '../widgets/court_header.dart';
import '../widgets/reviews_section.dart';
import '../widgets/section_card.dart';

class BookingPage extends StatefulWidget {
  final Court court;
  final List<Field> fields;
  final DateTime date;
  final List<String> allSlots;
  final String initialSlot;

  const BookingPage({
    super.key,
    required this.court,
    required this.fields,
    required this.date,
    required this.allSlots,
    required this.initialSlot,
  });

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  late DateTime _date;
  late final List<DateTime> _days;
  late Field _selectedField;

  int _start = -1;
  int _end = -1;
  
  PaymentMethod? _payment;
  final GlobalKey _paymentKey = GlobalKey();

  // Horarios de la sede
  String? _horaApertura;
  String? _horaCierre;

  int get _hoursCount => _start == -1 ? 0 : (_end - _start + 1);
  
  // Lógica modificada: Recargo de S/ 5 a partir de las 18:00
  double get _total {
    if (_start < 0) return 0;
    double sum = 0;
    for (int i = _start; i <= _end; i++) {
      final startHour = int.parse(widget.allSlots[i].split('-').first);
      if (startHour >= 18) {
        sum += (_selectedField.pricePerHour + 5.0);
      } else {
        sum += _selectedField.pricePerHour;
      }
    }
    return sum;
  }

  // Helper para saber si la reserva incluye tarifa nocturna
  bool get _hasNightSurcharge {
    if (_start < 0) return false;
    for (int i = _start; i <= _end; i++) {
      if (int.parse(widget.allSlots[i].split('-').first) >= 18) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _date = widget.date;
    final n = DateTime.now();
    final hoy = DateTime(n.year, n.month, n.day);
    _days = List.generate(7, (i) => DateTime(hoy.year, hoy.month, hoy.day + i));

    _selectedField = widget.fields.first;
    
    // Buscar la primera hora libre cerca de la hora inicial (flexible)
    _resetRange(prefer: widget.initialSlot);

    // Sincronizar con SQLite al abrir
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizarReservasDB();
    });
  }

  Future<void> _sincronizarReservasDB() async {
    final fechaStr = "${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}";
    final idCanchaReal = int.tryParse(_selectedField.id.split('-').first) ?? 1;
    
    // 1. Obtener horarios de la sede
    final idSede = int.tryParse(widget.court.id) ?? 1;
    final sede = await DatabaseHelper.instance.obtenerSede(idSede);
    if (sede != null && mounted) {
      _horaApertura = sede['hora_apertura']?.toString().substring(0, 5);
      _horaCierre = sede['hora_cierre']?.toString().substring(0, 5);
    }

    // 2. Obtener reservas ocupadas
    final reservasDB = await DatabaseHelper.instance.obtenerHorasOcupadas(idCanchaReal, fechaStr);
    
    if (mounted) {
      setState(() {
        for (var r in reservasDB) {
          final hIni = int.parse(r['hora_inicio'].toString().split(':').first);
          final hFin = int.parse(r['hora_fin'].toString().split(':').first);
          
          for (int h = hIni; h < hFin; h++) {
            final slotStr = "${h.toString().padLeft(2, '0')}-${(h + 1).toString().padLeft(2, '0')}";
            _selectedField.book(_date, [slotStr]);
          }
        }
        // Validar si el horario inicial sigue libre
        _resetRange(prefer: _start != -1 ? widget.allSlots[_start] : widget.initialSlot); 
      });
    }
  }

  // Comprueba si una hora está dentro del horario de la sede
  bool _isWithinSedeHours(int i) {
    if (_horaApertura == null || _horaCierre == null) return true;
    final slot = widget.allSlots[i];
    final start = slot.split('-').first;
    final end = slot.split('-').last;
    return start.compareTo(_horaApertura!) >= 0 && end.compareTo(_horaCierre!) <= 0;
  }

  bool _isFree(int i) {
    if (!_isWithinSedeHours(i)) return false;
    return !_selectedField.isBooked(_date, widget.allSlots[i]) &&
           !isSlotPast(_date, widget.allSlots[i]);
  }

  // Busca de forma flexible desde la hora deseada hacia adelante y atrás
  void _resetRange({String? prefer}) {
    _start = -1;
    _end = -1;
    int startIndex = 0;
    
    if (prefer != null) {
      final idx = widget.allSlots.indexOf(prefer);
      if (idx >= 0) startIndex = idx;
    }

    // Buscar desde la hora preferida hacia ADELANTE
    for (int i = startIndex; i < widget.allSlots.length; i++) {
      if (_isFree(i)) {
        _start = i;
        _end = i;
        return;
      }
    }
    // Si no hay, buscar hacia ATRÁS
    for (int i = startIndex - 1; i >= 0; i--) {
      if (_isFree(i)) {
        _start = i;
        _end = i;
        return;
      }
    }
  }

  void _selectField(Field f) {
    if (f.id == _selectedField.id) return;
    setState(() {
      _selectedField = f;
      _resetRange(prefer: _start != -1 ? widget.allSlots[_start] : widget.initialSlot);
    });
    _sincronizarReservasDB();
  }

  void _selectDay(DateTime d) {
    if (dateKey(d) == dateKey(_date)) return;
    setState(() {
      _date = d;
      _resetRange(prefer: _start != -1 ? widget.allSlots[_start] : widget.initialSlot);
    });
    _sincronizarReservasDB();
  }

  void _onSlotTap(int i) {
    if (!_isFree(i)) return;

    setState(() {
      if (_start == -1) {
        _start = i;
        _end = i;
      } else if (i == _start && _end == _start) {
        // Deseleccionar si toca el único seleccionado
        _start = -1;
        _end = -1;
      } else {
        int newStart = _start;
        int newEnd = _end;

        // Expandir el rango según hacia dónde hagamos clic
        if (i < _start) {
          newStart = i;
        } else if (i > _end) {
          newEnd = i;
        } else {
          // Si toca en medio del rango, reiniciamos la selección a ese punto
          newStart = i;
          newEnd = i;
        }

        // Validar que TODO el rango esté libre
        bool allFree = true;
        for (int k = newStart; k <= newEnd; k++) {
          if (!_isFree(k)) {
            allFree = false;
            break;
          }
        }

        if (allFree) {
          _start = newStart;
          _end = newEnd;
        } else {
          // Si hay una hora ocupada en medio, solo seleccionamos la hora tocada
          _start = i;
          _end = i;
        }
      }
    });
  }

  String get _rangeLabel {
    if (_start < 0) return 'Sin horario';
    final a = widget.allSlots[_start].split('-').first;
    final b = widget.allSlots[_end].split('-').last;
    return '$a:00 – $b:00';
  }

  Future<void> _confirm() async {
    final pay = _payment;
    if (_start < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona un horario')));
      return;
    }
    if (pay == null) {
      final ctx = _paymentKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.1);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona un método de pago')));
      return;
    }
    
    final start = widget.allSlots[_start].split('-').first;
    final end = widget.allSlots[_end].split('-').last;
    final total = _total;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Confirmar reserva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryRow('Sede', widget.court.sede),
            _summaryRow('Cancha', _selectedField.name),
            _summaryRow('Fecha', prettyDate(_date)),
            _summaryRow('Horario', '$start:00 - $end:00'),
            if (_hasNightSurcharge) 
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('* Incluye recargo nocturno (S/ 5 x hora)', style: TextStyle(fontSize: 11, color: Colors.green, fontStyle: FontStyle.italic)),
              ),
            _summaryRow('Total', money(total)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Pagar')),
        ],
      ),
    );

    if (ok == true) {
      int idMetodo = 1;
      if (pay == PaymentMethod.tarjeta) idMetodo = 2;
      if (pay == PaymentMethod.yape) idMetodo = 3;

      final tempReservation = Reservation(
        id: 0, 
        court: widget.court,
        field: _selectedField,
        date: _date,
        start: start,
        end: end,
        hours: _hoursCount,
        total: total,
        payment: pay,
      );

      final error = await appState.crearReserva(tempReservation, idMetodo);

      if (error != null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
        return;
      }

      if (mounted) Navigator.pop(context, true);
    }
  }

  Widget _summaryRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade600)),
            const Spacer(),
            Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KColors.background,
      appBar: AppBar(
        title: const Text('Reservar cancha'),
        backgroundColor: Colors.white,
        foregroundColor: KColors.textDark,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          CourtHeader(court: widget.court, date: _date),
          
          // --- BLOQUE NUEVO: HORARIO DE ATENCIÓN DE LA SEDE ---
          if (_horaApertura != null && _horaCierre != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, left: 2, right: 2),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: KColors.primaryLight.soft(0.3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: KColors.primaryLight),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.storefront_outlined, size: 16, color: KColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Horario de atención: $_horaApertura a $_horaCierre',
                      style: const TextStyle(fontSize: 13, color: KColors.primaryDark, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          // ----------------------------------------------------

          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.grid_view_rounded,
            title: widget.fields.length > 1 ? 'Elige la cancha' : 'Cancha',
            child: _buildFieldSelector(),
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.schedule,
            title: 'Elige tu horario',
            subtitle: 'Haz clic en la hora de inicio y en la hora de fin.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDayStrip(),
                const SizedBox(height: 14),
                _buildSlotGroups(),
                const SizedBox(height: 14),
                _buildLegend(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: _paymentKey,
            child: SectionCard(
              icon: Icons.payments_outlined,
              title: 'Método de pago',
              child: Column(
                children: [
                  _paymentTile(PaymentMethod.yape, 'Yape', 'Pago rápido con QR', Icons.qr_code_2, const Color(0xFF7B1FA2)),
                  const SizedBox(height: 10),
                  _paymentTile(PaymentMethod.tarjeta, 'Tarjeta', 'Crédito o débito', Icons.credit_card, const Color(0xFF1565C0)),
                  const SizedBox(height: 10),
                  _paymentTile(PaymentMethod.efectivo, 'Efectivo', 'Al llegar a la cancha', Icons.payments_outlined, const Color(0xFF2E7D32)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ReviewsSection(court: widget.court),
        ],
      ),
      bottomNavigationBar: _buildSummaryBar(),
    );
  }

  Widget _buildFieldSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.fields.length > 1) ...[
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.fields.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final f = widget.fields[i];
                final selected = f.id == _selectedField.id;
                return GestureDetector(
                  onTap: () => _selectField(f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? KColors.primaryLight : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected ? KColors.primary : KColors.border, width: selected ? 1.8 : 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 16, color: selected ? KColors.primary : KColors.textMuted),
                            const SizedBox(width: 6),
                            Text(f.name, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: selected ? KColors.primaryDark : KColors.textDark)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: KColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: KColors.border)),
          child: Row(
            children: [
              const Icon(Icons.layers_outlined, size: 16, color: KColors.textMuted),
              const SizedBox(width: 6),
              Expanded(child: Text(_selectedField.surface, style: const TextStyle(fontSize: 12.5, color: KColors.textDark))),
              Text('${money(_selectedField.pricePerHour)}/h', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: KColors.primaryDark)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDayStrip() {
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final d = _days[i];
          final selected = dateKey(d) == dateKey(_date);
          return GestureDetector(
            onTap: () => _selectDay(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 52,
              decoration: BoxDecoration(
                color: selected ? KColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: selected ? KColors.primary : KColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(i == 0 ? 'Hoy' : kDiasCortos[d.weekday - 1], style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: selected ? Colors.white : KColors.textMuted)),
                  const SizedBox(height: 2),
                  Text('${d.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: selected ? Colors.white : KColors.textDark)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlotGroups() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final w = (constraints.maxWidth - gap * 2) / 3;
        final children = <Widget>[];
        for (final fr in kFranjas) {
          final idxs = [for (var i = 0; i < widget.allSlots.length; i++) if (fr.containsSlot(widget.allSlots[i])) i];
          if (idxs.isEmpty) continue;
          children.add(Padding(
            padding: EdgeInsets.only(top: children.isEmpty ? 0 : 14, bottom: 8),
            child: Text(fr.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: KColors.textDark)),
          ));
          children.add(Wrap(spacing: gap, runSpacing: gap, children: idxs.map((i) => _buildSlotPill(i, w)).toList()));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
      },
    );
  }

  Widget _buildSlotPill(int i, double width) {
    final slot = widget.allSlots[i];
    final free = _isFree(i);
    final isSelected = _start >= 0 && i >= _start && i <= _end;

    Color bg = isSelected ? KColors.primary : (free ? Colors.white : Colors.grey.shade100);
    Color border = isSelected ? KColors.primary : (free ? KColors.textMuted.soft(0.5) : Colors.transparent);
    Color fg = isSelected ? Colors.white : (free ? KColors.textDark : Colors.grey.shade400);

    return GestureDetector(
      onTap: free ? () => _onSlotTap(i) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width, height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, border: Border.all(color: border, width: 1.3), borderRadius: BorderRadius.circular(12)),
        child: Text('${slot.split('-').first}:00', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg, decoration: free ? null : TextDecoration.lineThrough)),
      ),
    );
  }

  Widget _buildLegend() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Text('⬜ Disponible', style: TextStyle(fontSize: 11, color: Colors.grey)),
        Text('🟩 Seleccionado', style: TextStyle(fontSize: 11, color: Colors.grey)),
        Text('⬛ Ocupado/Cerrado', style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _paymentTile(PaymentMethod method, String title, String subtitle, IconData icon, Color color) {
    final selected = _payment == method;
    return InkWell(
      onTap: () => setState(() => _payment = method),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: selected ? color.soft(0.05) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? color : Colors.grey.shade300, width: selected ? 2 : 1)),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (selected) Icon(Icons.check_circle, color: color),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _start < 0 ? 'Sin horario' : '$_rangeLabel · $_hoursCount h',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.grey),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(_total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: KColors.primary)),
                    if (_hasNightSurcharge)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 3, left: 6),
                        child: Text('+ Recargo Nocturno', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: _start < 0 ? null : _confirm,
            child: Text(_payment == null ? 'Elegir pago' : 'Confirmar reserva'),
          ),
        ],
      ),
    );
  }
}