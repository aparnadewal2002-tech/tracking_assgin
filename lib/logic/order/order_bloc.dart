import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'order_event.dart';
part 'order_state.dart';

/// Shows the new-order prompt, then records accept or decline.
///
/// The dialog only opens when [OrderState.showPrompt] turns on.
class OrderBloc extends Bloc<OrderEvent, OrderState> {
  OrderBloc({bool tripInProgress = false})
    : super(OrderState(accepted: tripInProgress)) {
    on<OrderPromptRequested>(_onPrompt);
    on<OrderAccepted>(_onAccepted);
    on<OrderDeclined>(_onDeclined);
    on<OrderReset>(_onReset);
  }

  void _onPrompt(OrderPromptRequested event, Emitter<OrderState> emit) {
    emit(state.copyWith(showPrompt: true));
  }

  void _onAccepted(OrderAccepted event, Emitter<OrderState> emit) {
    emit(state.copyWith(showPrompt: false, accepted: true));
  }

  void _onDeclined(OrderDeclined event, Emitter<OrderState> emit) {
    emit(state.copyWith(showPrompt: false, accepted: false));
  }

  void _onReset(OrderReset event, Emitter<OrderState> emit) {
    emit(const OrderState(showPrompt: true));
  }
}
