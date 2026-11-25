enum ReportStatus { queued, pending, assigned, inProgress, resolved }

enum CaptureSource { camera, gallery, dashcam }

extension ReportStatusLabel on ReportStatus {
  String get label => switch (this) {
        ReportStatus.queued => 'Saved locally',
        ReportStatus.pending => 'Pending review',
        ReportStatus.assigned => 'Assigned',
        ReportStatus.inProgress => 'In progress',
        ReportStatus.resolved => 'Resolved',
      };
}

class FixlyReport {
  final String id;
  final String citizenId;
  final String evidencePath;
  final CaptureSource source;
  final DateTime createdAt;
  final String? category;
  final String description;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyM;
  final DateTime? gpsCapturedAt;
  final ReportStatus status;
  final String? resolutionProofPath;
  final String? resolutionNote;

  const FixlyReport({
    required this.id,
    required this.citizenId,
    required this.evidencePath,
    required this.source,
    required this.createdAt,
    this.category,
    this.description = '',
    this.latitude,
    this.longitude,
    this.gpsAccuracyM,
    this.gpsCapturedAt,
    this.status = ReportStatus.queued,
    this.resolutionProofPath,
    this.resolutionNote,
  });

  FixlyReport copyWith({ReportStatus? status, String? resolutionProofPath, String? resolutionNote}) => FixlyReport(
        id: id,
        citizenId: citizenId,
        evidencePath: evidencePath,
        source: source,
        createdAt: createdAt,
        category: category,
        description: description,
        latitude: latitude,
        longitude: longitude,
        gpsAccuracyM: gpsAccuracyM,
        gpsCapturedAt: gpsCapturedAt,
        status: status ?? this.status,
        resolutionProofPath: resolutionProofPath ?? this.resolutionProofPath,
        resolutionNote: resolutionNote ?? this.resolutionNote,
      );

  Map<String, dynamic> toJson() => {
        'id': id, 'citizenId': citizenId, 'evidencePath': evidencePath,
        'source': source.name, 'createdAt': createdAt.toIso8601String(),
        'category': category, 'description': description,
        'latitude': latitude, 'longitude': longitude,
        'gpsAccuracyM': gpsAccuracyM,
        'gpsCapturedAt': gpsCapturedAt?.toIso8601String(),
        'status': status.name,
        'resolutionProofPath': resolutionProofPath,
        'resolutionNote': resolutionNote,
      };

  factory FixlyReport.fromJson(Map<String, dynamic> json) => FixlyReport(
        id: json['id'] as String,
        citizenId: json['citizenId'] as String,
        evidencePath: json['evidencePath'] as String,
        source: CaptureSource.values.firstWhere(
          (s) => s.name == json['source'], orElse: () => CaptureSource.camera,
        ),
        createdAt: DateTime.parse(json['createdAt'] as String),
        category: json['category'] as String?,
        description: json['description'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        gpsAccuracyM: (json['gpsAccuracyM'] as num?)?.toDouble(),
        gpsCapturedAt: json['gpsCapturedAt'] == null ? null : DateTime.parse(json['gpsCapturedAt'] as String),
        status: ReportStatus.values.firstWhere(
          (s) => s.name == json['status'], orElse: () => ReportStatus.queued,
        ),
        resolutionProofPath: json['resolutionProofPath'] as String?,
        resolutionNote: json['resolutionNote'] as String?,
      );
}
