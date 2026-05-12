import 'dart:convert';
import 'dart:typed_data';

class PlanPoint {
  final String id;
  final String projectId;
  final String floorId;
  final String? pdfDocumentId;
  final double xRelative;
  final double yRelative;
  final int page;
  String title;
  String workType;
  String description;
  String? beforeImageBase64;
  String? afterImageBase64;
  final DateTime createdAt;
  final DateTime updatedAt;

  PlanPoint({
    String? id,
    required this.projectId,
    required this.floorId,
    this.pdfDocumentId,
    required this.xRelative,
    required this.yRelative,
    this.page = 1,
    this.title = "",
    this.workType = "",
    this.description = "",
    this.beforeImageBase64,
    this.afterImageBase64,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  bool get isCompleted => afterImageBase64 != null;

  Uint8List? get beforeImageBytes {
    final data = beforeImageBase64;
    if (data == null || data.isEmpty) {
      return null;
    }

    return base64Decode(data);
  }

  Uint8List? get afterImageBytes {
    final data = afterImageBase64;
    if (data == null || data.isEmpty) {
      return null;
    }

    return base64Decode(data);
  }

  PlanPoint copyWith({
    String? title,
    String? workType,
    String? description,
    String? beforeImageBase64,
    String? afterImageBase64,
    DateTime? updatedAt,
  }) {
    return PlanPoint(
      id: id,
      projectId: projectId,
      floorId: floorId,
      pdfDocumentId: pdfDocumentId,
      xRelative: xRelative,
      yRelative: yRelative,
      page: page,
      title: title ?? this.title,
      workType: workType ?? this.workType,
      description: description ?? this.description,
      beforeImageBase64: beforeImageBase64 ?? this.beforeImageBase64,
      afterImageBase64: afterImageBase64 ?? this.afterImageBase64,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'floorId': floorId,
      'pdfDocumentId': pdfDocumentId,
      'xRelative': xRelative,
      'yRelative': yRelative,
      'page': page,
      'title': title,
      'workType': workType,
      'description': description,
      'beforeImageBase64': beforeImageBase64,
      'afterImageBase64': afterImageBase64,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PlanPoint.fromJson(Map<String, dynamic> json) {
    final legacyImage = json['imageBase64'] as String?;

    return PlanPoint(
      id: json['id'] as String?,
      projectId: json['projectId'] as String? ?? '',
      floorId: json['floorId'] as String? ?? '',
      pdfDocumentId: json['pdfDocumentId'] as String?,
      xRelative: (json['xRelative'] as num).toDouble(),
      yRelative: (json['yRelative'] as num).toDouble(),
      page: (json['page'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? '',
      workType: json['workType'] as String? ?? '',
      description: json['description'] ?? "",
      beforeImageBase64: json['beforeImageBase64'] as String? ?? legacyImage,
      afterImageBase64: json['afterImageBase64'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
    );
  }
}
