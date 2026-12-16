import 'package:uuid/uuid.dart';

/// Generates globally unique ids so records can be synced to a cloud backend
/// later without id collisions.
class IdGenerator {
  IdGenerator._();
  static const _uuid = Uuid();
  static String next() => _uuid.v4();
}

/// A stable (cross-run) 31-bit hash, used for notification ids.
int stableHash(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
