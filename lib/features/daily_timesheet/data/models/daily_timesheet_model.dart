import 'package:equatable/equatable.dart';

class DailyTimesheetModel extends Equatable {
  final String dailyTimesheetId;
  final String? adminId;
  final String? employeeId;
  final String? createdBy;
  final String date; // YYYY-MM-DD
  final String description; // HTML string e.g. <p>work done.</p>
  final List<String> attachments;
  final String? createdAt;
  final String? updatedAt;

  const DailyTimesheetModel({
    required this.dailyTimesheetId,
    this.adminId,
    this.employeeId,
    this.createdBy,
    required this.date,
    required this.description,
    this.attachments = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory DailyTimesheetModel.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'];
    final parsedAttachments = <String>[];
    if (rawAttachments is List) {
      for (final item in rawAttachments) {
        if (item != null && item.toString().trim().isNotEmpty) {
          parsedAttachments.add(formatAttachmentUrl(item.toString()));
        }
      }
    }

    final rawDate = json['date']?.toString() ?? '';
    final normalizedDate =
        rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;

    return DailyTimesheetModel(
      dailyTimesheetId: json['dailyTimesheetId']?.toString() ?? '',
      adminId: json['adminId']?.toString(),
      employeeId: json['employeeId']?.toString(),
      createdBy: json['createdBy']?.toString(),
      date: normalizedDate,
      description: json['description']?.toString() ?? '',
      attachments: parsedAttachments,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toUpdateJson({
    required String date,
    required String description,
    required List<String> attachments,
  }) {
    return {
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'dailyTimesheetId': dailyTimesheetId,
      'adminId': adminId,
      'employeeId': employeeId,
      'createdBy': createdBy,
      'date': date,
      'description': description,
      'attachments': attachments,
    };
  }

  DailyTimesheetModel copyWith({
    String? dailyTimesheetId,
    String? adminId,
    String? employeeId,
    String? createdBy,
    String? date,
    String? description,
    List<String>? attachments,
    String? createdAt,
    String? updatedAt,
  }) {
    return DailyTimesheetModel(
      dailyTimesheetId: dailyTimesheetId ?? this.dailyTimesheetId,
      adminId: adminId ?? this.adminId,
      employeeId: employeeId ?? this.employeeId,
      createdBy: createdBy ?? this.createdBy,
      date: date ?? this.date,
      description: description ?? this.description,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Display author name fallback
  String get authorName {
    final name = createdBy?.trim();
    if (name != null && name.isNotEmpty) return name;
    return 'Unknown';
  }

  /// Clean plain text extracted from HTML description for previews & editing.
  String get plainDescription => htmlToPlainText(description);

  /// Converts HTML string to readable plain text while keeping line breaks.
  static String htmlToPlainText(String html) {
    if (html.trim().isEmpty) return '';
    var text = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</div\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");

    final lines = text
        .split('\n')
        .map((l) => l.trimRight())
        .toList();

    // Collapse consecutive empty lines and trim leading/trailing blank lines.
    final cleaned = <String>[];
    var lastBlank = true;
    for (final line in lines) {
      final isBlank = line.trim().isEmpty;
      if (isBlank && lastBlank) continue;
      cleaned.add(line);
      lastBlank = isBlank;
    }
    while (cleaned.isNotEmpty && cleaned.last.trim().isEmpty) {
      cleaned.removeLast();
    }
    return cleaned.join('\n').trim();
  }

  /// Converts plain multi-line text into clean HTML paragraphs for the API.
  static String plainTextToHtml(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';

    final paragraphs = trimmed.split(RegExp(r'\r?\n'));
    final buffer = StringBuffer();
    for (final line in paragraphs) {
      final escaped = line
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;');
      if (escaped.trim().isEmpty) {
        buffer.write('<p><br></p>');
      } else {
        buffer.write('<p>$escaped</p>');
      }
    }
    return buffer.toString();
  }

  /// Normalizes any relative filename/path to the full uploads URL.
  static String formatAttachmentUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    var clean = trimmed;
    if (clean.startsWith('/')) clean = clean.substring(1);
    if (clean.startsWith('uploads/')) {
      clean = clean.substring('uploads/'.length);
    }
    return 'http://api.mtechnosoft.xpertbizsolutions.com/uploads/$clean';
  }

  /// Checks whether an attachment URL points to an image.
  static bool isImageUrl(String url) {
    final clean = url.split('?').first.toLowerCase().trim();
    return clean.endsWith('.jpg') ||
        clean.endsWith('.jpeg') ||
        clean.endsWith('.png') ||
        clean.endsWith('.webp') ||
        clean.endsWith('.gif') ||
        clean.endsWith('.bmp');
  }

  /// Extracts a human-friendly file name from a URL or path.
  static String fileNameFromUrl(String url) {
    final clean = url.split('?').first;
    final lastSlash = clean.lastIndexOf('/');
    final rawName = lastSlash >= 0 ? clean.substring(lastSlash + 1) : clean;
    // Strip leading UUID prefix like "9e57de89-b242-4e27-9383-525555f8b867_file.png"
    final uuidPrefix = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}_',
    );
    return rawName.replaceFirst(uuidPrefix, '');
  }

  @override
  List<Object?> get props => [
        dailyTimesheetId,
        adminId,
        employeeId,
        createdBy,
        date,
        description,
        attachments,
        createdAt,
        updatedAt,
      ];
}
