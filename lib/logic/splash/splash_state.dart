part of 'splash_bloc.dart';

class SplashState extends Equatable {
  const SplashState({this.isReady = false});

  final bool isReady;

  @override
  List<Object?> get props => [isReady];
}
