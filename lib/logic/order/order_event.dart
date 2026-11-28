part of 'order_bloc.dart';

abstract class OrderEvent extends Equatable {
  const OrderEvent();

  @override
  List<Object?> get props => [];
}

class OrderPromptRequested extends OrderEvent {
  const OrderPromptRequested();
}

class OrderAccepted extends OrderEvent {
  const OrderAccepted();
}

class OrderDeclined extends OrderEvent {
  const OrderDeclined();
}

class OrderReset extends OrderEvent {
  const OrderReset();
}
