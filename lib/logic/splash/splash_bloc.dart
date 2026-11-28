import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'splash_event.dart';
part 'splash_state.dart';

/// Keeps the splash up for a short beat, then marks the app ready.
///
/// The wait lives in the bloc so the splash widget never owns a timer.
class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc() : super(const SplashState()) {
    on<SplashStarted>(_onStarted);
  }

  static const hold = Duration(milliseconds: 1800);

  Future<void> _onStarted(
    SplashStarted event,
    Emitter<SplashState> emit,
  ) async {
    await Future<void>.delayed(hold);
    if (isClosed) {
      return;
    }
    emit(const SplashState(isReady: true));
  }
}
