import 'plan_point.dart';

class ConstructionProject {
  final String id;
  final String name;
  final int floorCount;
  final List<FloorPlan> floors;
  final DateTime createdAt;
  final DateTime updatedAt;

  ConstructionProject({
    String? id,
    required this.name,
    required this.floorCount,
    required this.floors,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  int get recordCount {
    return floors.fold(0, (total, floor) => total + floor.records.length);
  }

  int get completedRecordCount {
    return floors.fold(
      0,
      (total, floor) =>
          total + floor.records.where((record) => record.isCompleted).length,
    );
  }

  ConstructionProject copyWith({
    String? name,
    int? floorCount,
    List<FloorPlan>? floors,
    DateTime? updatedAt,
  }) {
    return ConstructionProject(
      id: id,
      name: name ?? this.name,
      floorCount: floorCount ?? this.floorCount,
      floors: floors ?? this.floors,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'floorCount': floorCount,
      'floors': floors.map((floor) => floor.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ConstructionProject.fromJson(Map<String, dynamic> json) {
    final floorsJson = json['floors'];

    return ConstructionProject(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'İsimsiz Proje',
      floorCount: (json['floorCount'] as num?)?.toInt() ?? 0,
      floors: floorsJson is List
          ? floorsJson
                .whereType<Map>()
                .map(
                  (item) => FloorPlan.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : [],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
    );
  }
}

class FloorPlan {
  final String id;
  final int floorNumber;
  final String name;
  final String? pdfPath;
  final String? pdfBase64;
  final String? pdfFileName;
  final String? pdfDocumentId;
  final List<PlanPoint> records;

  FloorPlan({
    String? id,
    required this.floorNumber,
    required this.name,
    this.pdfPath,
    this.pdfBase64,
    this.pdfFileName,
    this.pdfDocumentId,
    this.records = const [],
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  bool get hasPdf => pdfPath != null || pdfBase64 != null;

  int get completedRecordCount {
    return records.where((record) => record.isCompleted).length;
  }

  FloorPlan copyWith({
    String? name,
    String? pdfPath,
    String? pdfBase64,
    String? pdfFileName,
    String? pdfDocumentId,
    List<PlanPoint>? records,
    bool clearPdfPath = false,
    bool clearPdfBase64 = false,
  }) {
    return FloorPlan(
      id: id,
      floorNumber: floorNumber,
      name: name ?? this.name,
      pdfPath: clearPdfPath ? null : pdfPath ?? this.pdfPath,
      pdfBase64: clearPdfBase64 ? null : pdfBase64 ?? this.pdfBase64,
      pdfFileName: pdfFileName ?? this.pdfFileName,
      pdfDocumentId: pdfDocumentId ?? this.pdfDocumentId,
      records: records ?? this.records,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'floorNumber': floorNumber,
      'name': name,
      'pdfPath': pdfPath,
      'pdfBase64': pdfBase64,
      'pdfFileName': pdfFileName,
      'pdfDocumentId': pdfDocumentId,
      'records': records.map((record) => record.toJson()).toList(),
    };
  }

  factory FloorPlan.fromJson(Map<String, dynamic> json) {
    final recordsJson = json['records'];

    return FloorPlan(
      id: json['id'] as String?,
      floorNumber: (json['floorNumber'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Kat',
      pdfPath: json['pdfPath'] as String?,
      pdfBase64: json['pdfBase64'] as String?,
      pdfFileName: json['pdfFileName'] as String?,
      pdfDocumentId: json['pdfDocumentId'] as String?,
      records: recordsJson is List
          ? recordsJson
                .whereType<Map>()
                .map(
                  (item) => PlanPoint.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : [],
    );
  }
}
