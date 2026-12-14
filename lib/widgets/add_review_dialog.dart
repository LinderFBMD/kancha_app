import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/reservation.dart';
import '../state/app_state.dart';

class AddReviewDialog extends StatefulWidget {
  final Reservation reservation;
  const AddReviewDialog({super.key, required this.reservation});

  @override
  State<AddReviewDialog> createState() => _AddReviewDialogState();
}

class _AddReviewDialogState extends State<AddReviewDialog> {
  int _rating = 0;
  final _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una calificación')));
      return;
    }
    setState(() => _isLoading = true);
    
    final error = await appState.agregarResena(
      widget.reservation.id, 
      widget.reservation.court.id, 
      _rating, 
      _controller.text.trim()
    );
    
    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Gracias por tu reseña!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('Reseñar ${widget.reservation.court.sede}', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          // FIX: Usamos Wrap y GestureDetector en lugar de IconButton
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4, // Espacio entre estrellas
            children: List.generate(5, (i) {
              return GestureDetector(
                onTap: () => setState(() => _rating = i + 1),
                child: Icon(
                  i < _rating ? Icons.star_rounded : Icons.star_outline_rounded, 
                  color: Colors.amber, 
                  size: 42,
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: '¿Qué tal estuvo la cancha?',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _isLoading ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: KColors.primary),
          child: _isLoading 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
              : const Text('Publicar'),
        ),
      ],
    );
  }
}