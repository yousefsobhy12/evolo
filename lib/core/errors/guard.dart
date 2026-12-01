import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

/// The only place in the app that catches. Nothing thrown inside [action]
/// can leave a repository or a service: it comes out as a `Left`.
///
/// An `Exception` means a database problem unless [onException] says
/// otherwise. Anything else is always an [UnexpectedFailure].
Future<Either<Failure, T>> guard<T>(
  Future<Either<Failure, T>> Function() action, {
  Failure Function(Exception error)? onException,
}) async {
  try {
    return await action();
  } on Object catch (error) {
    if (error is Exception && onException != null) {
      return Left(onException(error));
    }
    return Left(_toFailure(error));
  }
}

extension GuardedStream<T> on Stream<T> {
  /// Maps every event with [map]. Stream errors and exceptions thrown by
  /// [map] both become `Left`, so the Cubit only ever needs `fold`.
  Stream<Either<Failure, R>> mapToEither<R>(R Function(T event) map) {
    return transform(
      StreamTransformer<T, Either<Failure, R>>.fromHandlers(
        handleData: (data, sink) {
          try {
            sink.add(Right(map(data)));
          } on Object catch (error) {
            sink.add(Left(_toFailure(error)));
          }
        },
        handleError: (error, _, sink) => sink.add(Left(_toFailure(error))),
      ),
    );
  }
}

/// Same split as S4: `Exception` => database problem, anything else =>
/// a bug we did not expect.
Failure _toFailure(Object error) => error is Exception
    ? DatabaseFailure(cause: error)
    : UnexpectedFailure(cause: error);
