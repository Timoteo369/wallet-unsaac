import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/access_repository.dart';

final class VerifyAccess {
  const VerifyAccess();
}

sealed class AccessState {
  const AccessState();
}

final class AccessInitial extends AccessState {
  const AccessInitial();
}

final class AccessLoading extends AccessState {
  const AccessLoading();
}

final class AccessGranted extends AccessState {
  const AccessGranted();
}

final class AccessDenied extends AccessState {
  const AccessDenied(this.problem);
  final AccessProblem problem;
}

class AccessBloc extends Bloc<VerifyAccess, AccessState> {
  AccessBloc(AccessRepository repository) : super(const AccessInitial()) {
    on<VerifyAccess>((event, emit) async {
      if (state is AccessLoading) return;
      emit(const AccessLoading());
      try {
        await repository.verify();
        if (!emit.isDone) emit(const AccessGranted());
      } on AccessException catch (error) {
        if (!emit.isDone) emit(AccessDenied(error.problem));
      } on Exception {
        if (!emit.isDone) emit(const AccessDenied(AccessProblem.unknown));
      }
    });
  }
}
