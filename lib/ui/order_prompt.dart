import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/order/order_bloc.dart';
import '../logic/tracking/tracking_bloc.dart';

/// New order. Accept starts the live drive; decline leaves tracking stopped.
Future<void> showOrderPrompt(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('New order'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ORD-1842', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Anika Sharma'),
            Text('2 crates, cold drinks'),
            SizedBox(height: 12),
            Text('Warehouse'),
            Text('Lucknow Hub, 14 Hazratganj Road'),
            SizedBox(height: 8),
            Text('Destination'),
            Text('22 Vibhuti Khand, Gomti Nagar'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              dialogContext.read<OrderBloc>().add(const OrderDeclined());
              dialogContext.read<TrackingBloc>().add(const TrackingStopped());
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Decline order'),
          ),
          FilledButton(
            onPressed: () {
              dialogContext.read<OrderBloc>().add(const OrderAccepted());
              dialogContext.read<TrackingBloc>().add(const TrackingStarted());
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Accept order'),
          ),
        ],
      );
    },
  );
}
