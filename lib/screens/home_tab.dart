import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/constants.dart';
import '../core/slot_utils.dart';
import '../data/database_helper.dart';
import '../data/mock_data.dart'; // 👈 FIX: Import agregado
import '../models/court.dart';
import '../models/field.dart';
import '../models/sports.dart';
import '../widgets/court_card.dart';
import '../widgets/film_strip_hour_picker.dart';
import 'booking_page.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final List<DateTime> _days;
  List<Court> _courts = [];
  bool _isLoading = true;
  final TextEditingController _search = TextEditingController();

  int _selectedDay = 0;
  String? _franjaId;
  final Set<String> _sports = <String>{};
  String _query = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final hoy = DateTime(now.year, now.month, now.day);
    _days = List.generate(7, (i) => DateTime(hoy.year, hoy.month, hoy.day + i));
    
    _cargarDatosDesdeBD();
  }

  Future<void> _cargarDatosDesdeBD() async {
    setState(() => _isLoading = true);
    
    try {
      final data = await DatabaseHelper.instance.obtenerSedesYCanchasParaHome();
      final List<Court> nuevasCanchas = [];

      for (var sede in data) {
        final List<Field> fields = [];

        for (var cancha in sede['canchas']) {
          Set<String> sportsSet = {};
          for (String dep in cancha['deportes']) {
            if (dep == 'Fútbol') sportsSet.add(Sports.futbol);
            if (dep == 'Vóley') sportsSet.add(Sports.voley);
            if (dep == 'Básquet') sportsSet.add(Sports.basquet);
            if (dep == 'Tenis') sportsSet.add('Tenis');
            if (dep == 'Pádel') sportsSet.add('Pádel');
          }

          Map<String, Set<String>> booked = {};
          for (var r in cancha['reservas']) {
            final fecha = r['fecha'];
            final hIni = int.parse(r['inicio'].toString().split(':').first);
            final hFin = int.parse(r['fin'].toString().split(':').first);
            
            booked.putIfAbsent(fecha, () => {});
            for (int h = hIni; h < hFin; h++) {
              booked[fecha]!.add("${h.toString().padLeft(2, '0')}-${(h + 1).toString().padLeft(2, '0')}");
            }
          }

          fields.add(Field(
            id: cancha['id_cancha'].toString(),
            name: cancha['nombre'],
            sports: sportsSet.isEmpty ? {Sports.futbol} : sportsSet,
            surface: cancha['tipo_superficie'],
            pricePerHour: (cancha['precio_hora'] as num).toDouble(),
            booked: booked,
          ));
        }

        double minPrice = 0;
        Set<String> allSports = {};
        for (var f in fields) {
          if (minPrice == 0 || f.pricePerHour < minPrice) minPrice = f.pricePerHour;
          allSports.addAll(f.sports);
        }

        nuevasCanchas.add(Court(
          id: sede['id_sede'].toString(),
          sede: sede['nombre'],
          ciudad: sede['ciudad'] ?? 'Ciudad',
          direccion: sede['direccion'] ?? 'Direccion',
          rating: 5.0,
          emoji: allSports.isNotEmpty ? Sports.emoji(allSports.first) : '⚽',
          imageUrl: sede['imagen_url'],
          fields: fields,
        ));
      }

      // 👈 FIX: Inyectar las reseñas de prueba
      seedAllCourtsReviews(nuevasCanchas);

      if (mounted) {
        setState(() {
          _courts = nuevasCanchas;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error cargando sedes: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  DateTime get _day => _days[_selectedDay];

  Franja? get _franja => _franjaId == null ? null : kFranjas.firstWhere((f) => f.id == _franjaId);

  bool get _hasFilters => _query.isNotEmpty || _selectedDay != 0 || _franjaId != null || _sports.isNotEmpty;

  void _toggleSport(String sport) {
    setState(() {
      if (_sports.contains(sport)) {
        _sports.remove(sport);
      } else {
        _sports.add(sport);
      }
    });
  }

  void _clearSports() => setState(() => _sports.clear());

  List<String> get _slotsInScope {
    final fr = _franja;
    return kTimeSlots.where((s) => (fr == null || fr.containsSlot(s)) && !isSlotPast(_day, s)).toList();
  }

  List<Court> get _filtered {
    final q = _query.trim().toLowerCase();
    final slots = _slotsInScope;
    return _courts.where((c) {
      if (!c.hasAnySport(_sports)) return false;
      final fields = c.fieldsFor(_sports);
      final hasFree = fields.any((f) => slots.any((s) => f.isFreeAt(_day, s)));
      if (!hasFree) return false;
      return q.isEmpty || c.sede.toLowerCase().contains(q) || c.ciudad.toLowerCase().contains(q) || c.direccion.toLowerCase().contains(q);
    }).toList();
  }

  String _initialSlotFor(Court court) {
    final fields = court.fieldsFor(_sports);
    for (final s in _slotsInScope) {
      if (fields.any((f) => f.isFreeAt(_day, s))) return s;
    }
    return kTimeSlots.first;
  }

  void _clearFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _selectedDay = 0;
      _franjaId = null;
      _sports.clear();
    });
  }

  Future<void> _openBooking(Court court) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BookingPage(
          court: court,
          fields: court.fieldsFor(_sports),
          date: _day,
          allSlots: kTimeSlots,
          initialSlot: _initialSlotFor(court),
        ),
      ),
    );
    if (result == true && mounted) {
      _cargarDatosDesdeBD(); 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Reserva confirmada!'), behavior: SnackBarBehavior.floating, backgroundColor: KColors.primary),
      );
    }
  }

  Widget _buildSearch() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: KColors.border)),
      child: Row(
        children: [
          const Icon(Icons.search, color: KColors.textMuted, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: 'Buscar sede o distrito', hintStyle: TextStyle(color: KColors.textMuted, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayStrip() {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final selected = i == _selectedDay;
          final d = _days[i];
          return GestureDetector(
            onTap: () => setState(() => _selectedDay = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: selected ? KColors.primary : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? KColors.primary : KColors.border)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(i == 0 ? 'Hoy' : kDiasCortos[d.weekday - 1], style: TextStyle(fontSize: 12, height: 1.1, fontWeight: FontWeight.w600, color: selected ? Colors.white : KColors.textMuted)),
                    const SizedBox(height: 2),
                    Text('${d.day}', style: TextStyle(fontSize: 17, height: 1.1, fontWeight: FontWeight.bold, color: selected ? Colors.white : KColors.textDark)),
                    const SizedBox(height: 2),
                    Text(kMesesCortos[d.month - 1], style: TextStyle(fontSize: 9, height: 1.1, letterSpacing: 0.5, color: selected ? Colors.white70 : KColors.textMuted)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSportChips() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterPill(label: 'Todos', selected: _sports.isEmpty, onTap: _clearSports),
          for (final sport in Sports.all) ...[
            const SizedBox(width: 8),
            FilterPill(label: '${Sports.emoji(sport)} $sport', selected: _sports.contains(sport), onTap: () => _toggleSport(sport)),
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 48, color: KColors.textMuted),
          const SizedBox(height: 12),
          const Text('No hay sedes disponibles', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: KColors.textDark)),
          const SizedBox(height: 4),
          const Text('Prueba otro día o quita algún filtro.', textAlign: TextAlign.center, style: TextStyle(color: KColors.textMuted, fontSize: 13)),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: _clearFilters, child: const Text('Limpiar filtros')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final free = _filtered;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 10), child: _buildSearch()),
              _buildDayStrip(),
              const SizedBox(height: 10),
              FilmStripHourPicker(selectedId: _franjaId, onSelected: (id) => setState(() => _franjaId = id)),
              const SizedBox(height: 8),
              _buildSportChips(),
              const SizedBox(height: 8),
              const Divider(height: 1, color: KColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${free.length} ${free.length == 1 ? "sede" : "sedes"} con disponibilidad', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: KColors.textDark)),
                    ),
                    if (_hasFilters)
                      TextButton(
                        onPressed: _clearFilters,
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: KColors.primary),
                        child: const Text('Limpiar'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (free.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _buildEmpty())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => CourtCard(court: free[index], onBook: () => _openBooking(free[index])),
                childCount: free.length,
              ),
            ),
          ),
      ],
    );
  }
}