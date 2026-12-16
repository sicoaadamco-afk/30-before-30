/// Consistent error handling primitives shared by repositories and cubits.
library;

/// A domain-level error with a user-friendly [message].
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException($message${cause == null ? '' : ', $cause'})';
}

/// Thrown when user input fails validation before it reaches storage.
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// The outcome of an action triggered from the UI.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;

  /// Error message if this is a [Failure], otherwise null.
  String? get errorOrNull => switch (this) {
    Failure<T>(:final message) => message,
    Success<T>() => null,
  };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message);
  final String message;
}

/// Runs [action] and converts any thrown error into a [Failure] so that the
/// presentation layer never has to deal with raw exceptions.
Future<Result<T>> guard<T>(
  Future<T> Function() action, {
  String fallbackMessage = 'Something went wrong. Please try again.',
}) async {
  try {
    return Success(await action());
  } on AppException catch (e) {
    return Failure(e.message);
  } catch (_) {
    return Failure(fallbackMessage);
  }
}
