part of 'order_bloc.dart';

class OrderState extends Equatable {
  const OrderState({this.showPrompt = false, this.accepted = false});

  final bool showPrompt;
  final bool accepted;

  OrderState copyWith({bool? showPrompt, bool? accepted}) {
    return OrderState(
      showPrompt: showPrompt ?? this.showPrompt,
      accepted: accepted ?? this.accepted,
    );
  }

  @override
  List<Object?> get props => [showPrompt, accepted];
}
