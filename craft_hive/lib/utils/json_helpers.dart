Map<String, dynamic> jsonMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> jsonList(dynamic value) {
  if (value is! List) {
    return <Map<String, dynamic>>[];
  }
  return value.map(jsonMap).toList();
}

String displayCount(dynamic value) {
  final count = int.tryParse(value?.toString() ?? '') ?? 0;
  if (count >= 1000000) {
    return '${(count / 1000000).toStringAsFixed(1)} jt';
  }
  if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1)} rb';
  }
  return '$count';
}
