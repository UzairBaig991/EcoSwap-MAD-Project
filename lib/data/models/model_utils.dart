import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads a date that may be stored as a Firestore [Timestamp], an ISO string,
/// or be missing (e.g. a pending server timestamp).
DateTime readDate(Object? value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? fallback ?? DateTime.now();
  return fallback ?? DateTime.now();
}

double readDouble(Object? value, [double fallback = 0]) => value is num ? value.toDouble() : fallback;

int readInt(Object? value, [int fallback = 0]) => value is num ? value.toInt() : fallback;

String readString(Object? value, [String fallback = '']) => value is String ? value : fallback;

String? readNullableString(Object? value) => value is String && value.trim().isNotEmpty ? value : null;

Map<String, dynamic> readMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
