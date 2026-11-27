import 'package:flutter/material.dart';

class FieldLegend extends StatelessWidget {
  const FieldLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: const [
        _LegendDot(color: Color(0xFFE0B445), label: 'Zona sem corrida'),
        _LegendDot(color: Color(0xFFFF7A18), label: 'Pylons'),
        _LegendDot(color: Color(0xFFF7F7F2), label: 'Linhas de jarda'),
        _LegendDot(color: Color(0xFF0C5A2A), label: 'End zone (10 yd)'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Colors.white24),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
