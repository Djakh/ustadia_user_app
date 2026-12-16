// Tolerant readers for the IELTS practice answers.

Iterable<Map<String, dynamic>> jsonMaps(Object? value) =>
    value is List ? value.whereType<Map>().map(Map<String, dynamic>.from) : const [];

List<String> jsonStrings(Object? value) =>
    value is List ? value.map((item) => item?.toString() ?? '').toList() : const [];

int jsonInt(Object? value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? fallback;

double? jsonDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
