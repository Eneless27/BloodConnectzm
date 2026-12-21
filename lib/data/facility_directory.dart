import 'dart:convert';

import 'package:flutter/services.dart';

class HealthFacility {
  const HealthFacility({
    required this.id,
    required this.registryCode,
    required this.name,
    required this.type,
    required this.province,
    required this.district,
    required this.phone,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String registryCode;
  final String name;
  final String type;
  final String province;
  final String district;
  final String phone;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;
}

class HealthFacilityDirectory {
  static Future<List<HealthFacility>>? _cachedFacilities;

  Future<List<HealthFacility>> load() =>
      _cachedFacilities ??= _loadFromRegistrySnapshot();

  Future<List<HealthFacility>> _loadFromRegistrySnapshot() async {
    final csv = await rootBundle.loadString('assets/zambia_facilities.csv');
    final lines = const LineSplitter().convert(csv);
    if (lines.isEmpty) return const [];

    final headers = _parseCsvLine(lines.first);
    final facilities = <HealthFacility>[];
    for (final line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final values = _parseCsvLine(line);
      final row = <String, String>{};
      for (var index = 0; index < headers.length; index++) {
        row[headers[index]] = index < values.length ? values[index].trim() : '';
      }

      final type = row['facility_type'] ?? '';
      final typeLower = type.toLowerCase();
      final isHospitalOrClinic = typeLower.contains('hospital') ||
          typeLower.contains('clinic') ||
          typeLower.contains('health centre');
      if (!isHospitalOrClinic ||
          row['operation_status']?.toLowerCase() != 'operational' ||
          row['registry_status']?.toLowerCase() != 'published') {
        continue;
      }

      final id = row['uuid'] ?? '';
      final name = row['name'] ?? '';
      final province = row['province'] ?? '';
      final district = row['district'] ?? '';
      if (id.isEmpty || name.isEmpty || province.isEmpty || district.isEmpty) {
        continue;
      }

      facilities.add(HealthFacility(
        id: id,
        registryCode: row['zhfr_id'] ?? row['mfl_code'] ?? id,
        name: name,
        type: type,
        province: province,
        district: district,
        phone: row['phone'] ?? '',
        latitude: double.tryParse(row['latitude'] ?? ''),
        longitude: double.tryParse(row['longitude'] ?? ''),
      ));
    }
    return List.unmodifiable(facilities);
  }

  List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final field = StringBuffer();
    var quoted = false;
    for (var index = 0; index < line.length; index++) {
      final character = line[index];
      if (character == '"') {
        if (quoted && index + 1 < line.length && line[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (character == ',' && !quoted) {
        fields.add(field.toString());
        field.clear();
      } else {
        field.write(character);
      }
    }
    fields.add(field.toString());
    return fields;
  }
}
