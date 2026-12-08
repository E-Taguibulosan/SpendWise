/// Base exception for expected data-layer failures.
class BackendException implements Exception {
  const BackendException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Thrown when an expense or budget has invalid user-provided values.
class ValidationException extends BackendException {
  const ValidationException(super.message);
}

/// Thrown when an operation refers to a record that does not exist.
class RecordNotFoundException extends BackendException {
  const RecordNotFoundException(super.message);
}
