import 'dart:convert';

class SelectDaysEntity {
  final int id;
  final String dayName;
  final String shortName;

  const SelectDaysEntity({
    required this.id,
    required this.dayName,
    required this.shortName,
  });

  factory SelectDaysEntity.fromMap(Map<String, dynamic> map) {
    final dynamic rawId = map['id'] ?? map['day_id'];
    final int parsedId =
        rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final String name =
        (map['day_name'] ?? map['name'] ?? map['day'] ?? '').toString();
    final String short =
        (map['short_name'] ?? map['short'] ?? _abbr(name)).toString();

    return SelectDaysEntity(id: parsedId, dayName: name, shortName: short);
  }

  Map<String, dynamic> toMap() =>
      {'id': id, 'day_name': dayName, 'short_name': shortName};

  factory SelectDaysEntity.fromJson(String source) =>
      SelectDaysEntity.fromMap(jsonDecode(source) as Map<String, dynamic>);

  String toJson() => jsonEncode(toMap());

  static List<SelectDaysEntity> listFromJson(String source) {
    final dynamic parsed = jsonDecode(source);
    if (parsed is List) {
      return parsed
          .whereType<Map<String, dynamic>>()
          .map(SelectDaysEntity.fromMap)
          .toList();
    }
    if (parsed is Map) {
      final dynamic data = parsed['data'] ?? parsed['results'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(SelectDaysEntity.fromMap)
            .toList();
      }
    }
    return const <SelectDaysEntity>[];
  }

  static List<SelectDaysEntity> listFromDynamic(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(SelectDaysEntity.fromMap)
          .toList();
    }
    if (data is Map) {
      final dynamic inner = data['data'] ?? data['results'];
      if (inner is List) {
        return inner
            .whereType<Map<String, dynamic>>()
            .map(SelectDaysEntity.fromMap)
            .toList();
      }
    }
    return const <SelectDaysEntity>[];
  }

  SelectDaysEntity copyWith({int? id, String? dayName, String? shortName}) {
    return SelectDaysEntity(
      id: id ?? this.id,
      dayName: dayName ?? this.dayName,
      shortName: shortName ?? this.shortName,
    );
  }

  @override
  String toString() =>
      'SelectDaysEntity(id: $id, dayName: $dayName, shortName: $shortName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SelectDaysEntity &&
          other.id == id &&
          other.dayName == dayName &&
          other.shortName == shortName);

  @override
  int get hashCode => Object.hash(id, dayName, shortName);
}

String _abbr(String name) {
  if (name.isEmpty) return '';
  if (name.length <= 3) return name.toUpperCase();
  return name.substring(0, 3).toUpperCase();
}
