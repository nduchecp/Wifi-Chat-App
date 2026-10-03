import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../data/models.dart';

class TickIcon extends StatelessWidget {
  final DeliveryStatus status;
  final Color color;
  final double size;

  const TickIcon({
    super.key,
    required this.status,
    required this.color,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DeliveryStatus.pending:
        return Icon(
          PhosphorIcons.clock(),
          size: size,
          color: color.withValues(alpha: 0.8),
        );
      case DeliveryStatus.sent:
        return Icon(
          PhosphorIcons.check(),
          size: size,
          color: color,
        );
      case DeliveryStatus.delivered:
        return Icon(
          PhosphorIcons.checks(),
          size: size + 2,
          color: color,
        );
    }
  }
}
