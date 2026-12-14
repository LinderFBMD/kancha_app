import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/slot_utils.dart';

/// Chip de filtro reutilizable (franjas y deportes).
class FilterPill extends StatelessWidget {
  final String label;
  final String? caption;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? KColors.primaryDark : KColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? KColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? KColors.primary : KColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: fg,
              ),
            ),
            if (caption != null) ...[
              const SizedBox(width: 5),
              Text(
                caption!,
                style: TextStyle(fontSize: 11, color: fg.soft(0.75)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Antes: tira de película con 17 franjas de 1 hora.
/// Ahora: "Cualquier hora / Mañana / Tarde / Noche" (selectedId == null = cualquier hora).
/// (Se mantiene el nombre del archivo/clase para no romper imports; puedes renombrarlo.)
class FilmStripHourPicker extends StatelessWidget {
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  const FilmStripHourPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterPill(
            label: 'Cualquier hora',
            icon: Icons.schedule,
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final f in kFranjas) ...[
            const SizedBox(width: 8),
            FilterPill(
              label: f.label,
              caption: f.rangeLabel,
              icon: f.icon,
              selected: selectedId == f.id,
              onTap: () => onSelected(f.id),
            ),
          ],
        ],
      ),
    );
  }
}