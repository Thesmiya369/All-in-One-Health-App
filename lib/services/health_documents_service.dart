import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/storage/hive_service.dart';

enum HealthRecordCategory {
  labReports,
  surgeries,
  prescriptions,
  medicineList,
  certificates,
  consultations,
  imaging,
  other,
}

extension HealthRecordCategoryLabel on HealthRecordCategory {
  String get label {
    switch (this) {
      case HealthRecordCategory.labReports:
        return 'Lab Reports';
      case HealthRecordCategory.surgeries:
        return 'Surgeries';
      case HealthRecordCategory.prescriptions:
        return 'Prescriptions';
      case HealthRecordCategory.medicineList:
        return 'Medicine List';
      case HealthRecordCategory.certificates:
        return 'Certificates';
      case HealthRecordCategory.consultations:
        return 'Consultations';
      case HealthRecordCategory.imaging:
        return 'Imaging';
      case HealthRecordCategory.other:
      default:
        return 'Other';
    }
  }
}

enum HealthAttachmentType { image, document }

class HealthNumericEntry {
  const HealthNumericEntry({
    this.label = '',
    this.value,
    this.unit = '',
    this.referenceRange = '',
  });

  final String label;
  final double? value;
  final String unit;
  final String referenceRange;

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'value': value,
      'unit': unit,
      'referenceRange': referenceRange,
    };
  }

  factory HealthNumericEntry.fromMap(Map<dynamic, dynamic> map) {
    return HealthNumericEntry(
      label: (map['label'] ?? '').toString(),
      value: map['value'] is num ? (map['value'] as num).toDouble() : null,
      unit: (map['unit'] ?? '').toString(),
      referenceRange: (map['referenceRange'] ?? '').toString(),
    );
  }
}

class HealthAttachment {
  const HealthAttachment({
    required this.id,
    required this.path,
    required this.fileName,
    required this.type,
    this.ocrText = '',
    this.inlineDataBase64 = '',
  });

  final String id;
  final String path;
  final String fileName;
  final HealthAttachmentType type;
  final String ocrText;
  final String inlineDataBase64;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'fileName': fileName,
      'type': type.name,
      'ocrText': ocrText,
      'inlineDataBase64': inlineDataBase64,
    };
  }

  factory HealthAttachment.fromMap(Map<dynamic, dynamic> map) {
    final typeName = (map['type'] ?? HealthAttachmentType.document.name).toString();
    final type = HealthAttachmentType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => HealthAttachmentType.document,
    );
    return HealthAttachment(
      id: (map['id'] ?? '').toString(),
      path: (map['path'] ?? '').toString(),
      fileName: (map['fileName'] ?? '').toString(),
      type: type,
      ocrText: (map['ocrText'] ?? '').toString(),
      inlineDataBase64: (map['inlineDataBase64'] ?? '').toString(),
    );
  }
}

class HealthDocumentRecord {
  const HealthDocumentRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.recordedAt,
    this.customFolder = '',
    this.doctor = '',
    this.facility = '',
    this.notes = '',
    this.testType = '',
    this.numericValue,
    this.numericUnit = '',
    this.numericEntries = const <HealthNumericEntry>[],
    this.attachments = const <HealthAttachment>[],
    this.tags = const <String>[],
  });

  final String id;
  final String title;
  final HealthRecordCategory category;
  final DateTime recordedAt;
  final String customFolder;
  final String doctor;
  final String facility;
  final String notes;
  final String testType;
  final double? numericValue;
  final String numericUnit;
  final List<HealthNumericEntry> numericEntries;
  final List<HealthAttachment> attachments;
  final List<String> tags;

  String get combinedOcrText => attachments.map((e) => e.ocrText).join('\n');

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'recordedAt': recordedAt.toIso8601String(),
      'customFolder': customFolder,
      'doctor': doctor,
      'facility': facility,
      'notes': notes,
      'testType': testType,
      'numericValue': numericValue,
      'numericUnit': numericUnit,
      'numericEntries': numericEntries.map((e) => e.toMap()).toList(),
      'attachments': attachments.map((e) => e.toMap()).toList(),
      'tags': tags,
    };
  }

  factory HealthDocumentRecord.fromMap(Map<dynamic, dynamic> map) {
    final categoryName = (map['category'] ?? HealthRecordCategory.other.name).toString();
    final category = HealthRecordCategory.values.firstWhere(
      (e) => e.name == categoryName,
      orElse: () => HealthRecordCategory.other,
    );
    final attachmentsRaw = (map['attachments'] as List?) ?? <dynamic>[];
    final numericEntriesRaw = (map['numericEntries'] as List?) ?? <dynamic>[];
    final tagsRaw = (map['tags'] as List?) ?? <dynamic>[];
    final entries = numericEntriesRaw
        .whereType<Map>()
        .map((e) => HealthNumericEntry.fromMap(Map<dynamic, dynamic>.from(e)))
        .toList();
    final legacyValue = map['numericValue'] is num ? (map['numericValue'] as num).toDouble() : null;
    final legacyUnit = (map['numericUnit'] ?? '').toString();
    return HealthDocumentRecord(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      category: category,
      recordedAt: DateTime.tryParse((map['recordedAt'] ?? '').toString()) ?? DateTime.now(),
      customFolder: (map['customFolder'] ?? '').toString(),
      doctor: (map['doctor'] ?? '').toString(),
      facility: (map['facility'] ?? '').toString(),
      notes: (map['notes'] ?? '').toString(),
      testType: (map['testType'] ?? '').toString(),
      numericValue: entries.isNotEmpty ? entries.first.value : legacyValue,
      numericUnit: entries.isNotEmpty ? entries.first.unit : legacyUnit,
      numericEntries: entries.isNotEmpty
          ? entries
          : (legacyValue != null || legacyUnit.isNotEmpty
              ? <HealthNumericEntry>[HealthNumericEntry(value: legacyValue, unit: legacyUnit)]
              : const <HealthNumericEntry>[]),
      attachments: attachmentsRaw
          .whereType<Map>()
          .map((e) => HealthAttachment.fromMap(Map<dynamic, dynamic>.from(e)))
          .toList(),
      tags: tagsRaw.map((e) => e.toString()).toList(),
    );
  }
}

class HealthDocumentsState {
  const HealthDocumentsState({
    this.records = const <HealthDocumentRecord>[],
    this.customFolders = const <String>[],
    this.query = '',
    this.categoryFilter,
    this.isLoading = false,
    this.error,
  });

  final List<HealthDocumentRecord> records;
  final List<String> customFolders;
  final String query;
  final HealthRecordCategory? categoryFilter;
  final bool isLoading;
  final String? error;

  List<HealthDocumentRecord> get filteredRecords {
    final q = query.trim().toLowerCase();
    final matched = records.where((record) {
      final categoryMatch = categoryFilter == null || record.category == categoryFilter;
      if (!categoryMatch) return false;
      if (q.isEmpty) return true;
      return searchScore(record, q) > 0;
    }).toList();

    matched.sort((a, b) {
      final scoreCompare = searchScore(b, q).compareTo(searchScore(a, q));
      if (scoreCompare != 0) return scoreCompare;
      return b.recordedAt.compareTo(a.recordedAt);
    });
    return matched;
  }

  HealthDocumentsState copyWith({
    List<HealthDocumentRecord>? records,
    List<String>? customFolders,
    String? query,
    HealthRecordCategory? categoryFilter,
    bool clearCategoryFilter = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return HealthDocumentsState(
      records: records ?? this.records,
      customFolders: customFolders ?? this.customFolders,
      query: query ?? this.query,
      categoryFilter: clearCategoryFilter ? null : (categoryFilter ?? this.categoryFilter),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error,
    );
  }
}

class HealthTrendPoint {
  const HealthTrendPoint(this.date, this.value);
  final DateTime date;
  final double value;
}

class HealthAnalysisSummary {
  const HealthAnalysisSummary({
    required this.insights,
    required this.trendPoints,
  });

  final List<String> insights;
  final List<HealthTrendPoint> trendPoints;
}

class HealthDocumentsController extends StateNotifier<HealthDocumentsState> {
  HealthDocumentsController() : super(const HealthDocumentsState(isLoading: true)) {
    _load();
  }

  static const String _recordsKey = 'health_document_records';
  static const String _customFoldersKey = 'health_document_custom_folders';

  Future<void> _load() async {
    try {
      final box = await HiveService.openBox(HiveService.healthBoxName);
      final raw = box.get(_recordsKey, defaultValue: <dynamic>[]);
      final customFoldersRaw = box.get(_customFoldersKey, defaultValue: <dynamic>[]);
      final records = (raw as List)
          .whereType<Map>()
          .map((e) => HealthDocumentRecord.fromMap(Map<dynamic, dynamic>.from(e)))
          .toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      final customFolders = (customFoldersRaw as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toSet().toList()
        ..sort();
      state = state.copyWith(records: records, customFolders: customFolders, isLoading: false, clearError: true);
    } catch (e) {
      state = state.copyWith(
        records: const <HealthDocumentRecord>[],
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _save() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_recordsKey, state.records.map((e) => e.toMap()).toList());
    await box.put(_customFoldersKey, state.customFolders);
  }

  Future<void> addRecord(HealthDocumentRecord record) async {
    final next = <HealthDocumentRecord>[record, ...state.records]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    state = state.copyWith(records: next, clearError: true);
    await _save();
  }

  Future<void> updateRecord(HealthDocumentRecord record) async {
    final next = state.records
        .map((existing) => existing.id == record.id ? record : existing)
        .toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    state = state.copyWith(records: next, clearError: true);
    await _save();
  }

  Future<void> removeRecord(String id) async {
    final next = state.records.where((e) => e.id != id).toList();
    state = state.copyWith(records: next, clearError: true);
    await _save();
  }

  Future<void> addCustomFolder(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final next = {...state.customFolders, trimmed}.toList()..sort();
    state = state.copyWith(customFolders: next, clearError: true);
    await _save();
  }

  Future<void> removeCustomFolder(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final nextFolders = state.customFolders.where((folder) => folder != trimmed).toList()..sort();
    final nextRecords = state.records
        .map((record) => record.customFolder == trimmed
            ? HealthDocumentRecord(
                id: record.id,
                title: record.title,
                category: record.category,
                recordedAt: record.recordedAt,
                customFolder: '',
                doctor: record.doctor,
                facility: record.facility,
                notes: record.notes,
                testType: record.testType,
                numericValue: record.numericValue,
                numericUnit: record.numericUnit,
                numericEntries: record.numericEntries,
                attachments: record.attachments,
                tags: record.tags,
              )
            : record)
        .toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    state = state.copyWith(records: nextRecords, customFolders: nextFolders, clearError: true);
    await _save();
  }

  void setQuery(String value) {
    state = state.copyWith(query: value, clearError: true);
  }

  void setCategoryFilter(HealthRecordCategory? category) {
    if (category == null) {
      state = state.copyWith(clearCategoryFilter: true, clearError: true);
      return;
    }
    state = state.copyWith(categoryFilter: category, clearError: true);
  }

  HealthAnalysisSummary buildAnalysis() {
    final insights = <String>[];
    final trendPoints = <HealthTrendPoint>[];

    final medicationBoxRecords = state.records.where((r) => r.category == HealthRecordCategory.medicineList).toList();
    if (medicationBoxRecords.isNotEmpty) {
      insights.add(
        'Medicine list has ${medicationBoxRecords.length} updated entries in your records.',
      );
    }

    final numericLabRecords = state.records
        .where((r) => r.category == HealthRecordCategory.labReports && r.numericValue != null)
        .toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    for (final record in numericLabRecords.take(10)) {
      trendPoints.add(HealthTrendPoint(record.recordedAt, record.numericValue!));
    }

    final cholesterol = numericLabRecords
        .where((r) => r.testType.toLowerCase().contains('cholesterol') || r.title.toLowerCase().contains('cholesterol'))
        .toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    if (cholesterol.length >= 2) {
      final first = cholesterol.first.numericValue!;
      final last = cholesterol.last.numericValue!;
      if (last > first) {
        insights.add('Cholesterol is slightly increasing over your last ${cholesterol.length} recorded tests.');
      } else if (last < first) {
        insights.add('Cholesterol is improving compared to earlier recorded tests.');
      } else {
        insights.add('Cholesterol has remained stable across recent records.');
      }
    }

    if (insights.isEmpty) {
      insights.add('Add more dated records to unlock deeper trend analysis.');
    }

    return HealthAnalysisSummary(insights: insights, trendPoints: trendPoints);
  }

  Future<String> exportCsv() async {
    final records = state.filteredRecords;
       final lines = <String>[
      'Title,Category,DateTime,Doctor,Facility,TestType,NumericValue,Unit,ReferenceRange,Notes,Tags,AttachmentCount',
      ...records.map((r) {
        final firstEntry = r.numericEntries.isNotEmpty ? r.numericEntries.first : null;
        final row = <String>[
          r.title,
          r.category.label,
          r.recordedAt.toIso8601String(),
          r.doctor,
          r.facility,
          r.testType,
          firstEntry?.value?.toString() ?? r.numericValue?.toString() ?? '',
          firstEntry?.unit ?? r.numericUnit,
          firstEntry?.referenceRange ?? '',
          r.notes.replaceAll('\n', ' '),
          r.tags.join('|'),
          r.attachments.length.toString(),
        ];
        return row.map(_escapeCsv).join(',');
      }),
    ];

    final bytes = utf8.encode(lines.join('\n'));
    return _writeExportFile(
      fileName: 'health_records_export_${DateTime.now().millisecondsSinceEpoch}.csv',
      bytes: Uint8List.fromList(bytes),
    );
  }

  Future<String> exportExcel() async {
    final excel = Excel.createExcel();
    final sheet = excel['Records'];
    sheet.appendRow(<CellValue>[
      TextCellValue('Title'),
      TextCellValue('Category'),
      TextCellValue('DateTime'),
      TextCellValue('Doctor'),
      TextCellValue('Facility'),
      TextCellValue('TestType'),
      TextCellValue('NumericValue'),
      TextCellValue('Unit'),
      TextCellValue('ReferenceRange'),
      TextCellValue('Notes'),
      TextCellValue('Tags'),
      TextCellValue('AttachmentCount'),
    ]);

    for (final r in state.filteredRecords) {
      final firstEntry = r.numericEntries.isNotEmpty ? r.numericEntries.first : null;
      sheet.appendRow(<CellValue>[
        TextCellValue(r.title),
        TextCellValue(r.category.label),
        TextCellValue(r.recordedAt.toIso8601String()),
        TextCellValue(r.doctor),
        TextCellValue(r.facility),
        TextCellValue(r.testType),
        TextCellValue(firstEntry?.value?.toString() ?? r.numericValue?.toString() ?? ''),
        TextCellValue(firstEntry?.unit ?? r.numericUnit),
        TextCellValue(firstEntry?.referenceRange ?? ''),
        TextCellValue(r.notes),
        TextCellValue(r.tags.join('|')),
        IntCellValue(r.attachments.length),
      ]);
    }

    final summary = buildAnalysis();
    final summarySheet = excel['Summary'];
    summarySheet.appendRow(<CellValue>[TextCellValue('Insight')]);
    for (final insight in summary.insights) {
      summarySheet.appendRow(<CellValue>[TextCellValue(insight)]);
    }

    final bytes = excel.save() ?? <int>[];
    return _writeExportFile(
      fileName: 'health_records_export_${DateTime.now().millisecondsSinceEpoch}.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }

  Future<void> exportPdf() async {
    final summary = buildAnalysis();
    final records = state.filteredRecords;
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return <pw.Widget>[
            pw.Text('Health Records Report', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Total records: ${records.length}'),
            pw.SizedBox(height: 16),
            pw.Text('Insights', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            ...summary.insights.map((e) => pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 6),
                  child: pw.Text('- $e'),
                )),
            pw.SizedBox(height: 16),
            pw.Text('Records', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            ...records.take(100).map(
                  (r) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('${r.title} (${r.category.label})', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text('Date: ${r.recordedAt.toIso8601String()}'),
                          if (r.doctor.isNotEmpty) pw.Text('Doctor: ${r.doctor}'),
                          if (r.notes.isNotEmpty) pw.Text('Notes: ${r.notes}'),
                        ],
                      ),
                    ),
                  ),
                ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  Future<String> _writeExportFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  String _escapeCsv(String input) {
    if (input.contains(',') || input.contains('"') || input.contains('\n')) {
      final escaped = input.replaceAll('"', '""');
      return '"$escaped"';
    }
    return input;
  }
}

class SearchMatch {
  const SearchMatch({
    required this.label,
    required this.text,
    this.isOcr = false,
  });

  final String label;
  final String text;
  final bool isOcr;
}

SearchMatch? findSearchMatch(HealthDocumentRecord record, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) return null;

  final fields = <SearchMatch>[
    SearchMatch(label: 'Title', text: record.title),
    SearchMatch(label: 'Category', text: record.category.label),
    SearchMatch(label: 'Folder', text: record.customFolder),
    SearchMatch(label: 'Doctor', text: record.doctor),
    SearchMatch(label: 'Facility', text: record.facility),
    SearchMatch(label: 'Test', text: record.testType),
    SearchMatch(label: 'Notes', text: record.notes),
  ];

  for (final attachment in record.attachments) {
    if (attachment.fileName.trim().isNotEmpty) {
      fields.add(
        SearchMatch(
          label: 'File',
          text: attachment.fileName,
        ),
      );
    }
    if (attachment.ocrText.trim().isNotEmpty) {
      fields.add(
        SearchMatch(
          label: 'OCR',
          text: attachment.ocrText,
          isOcr: true,
        ),
      );
    }
  }

  for (final field in fields) {
    if (field.text.toLowerCase().contains(trimmed)) {
      return field;
    }
  }
  return null;
}

int searchScore(HealthDocumentRecord record, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) return 1;

  var score = 0;

  void scoreField(String value, int exactWeight, int containsWeight) {
    final lower = value.trim().toLowerCase();
    if (lower.isEmpty) return;
    if (lower == trimmed) {
      score += exactWeight;
      return;
    }
    if (lower.startsWith(trimmed)) {
      score += containsWeight + 4;
      return;
    }
    if (lower.contains(trimmed)) {
      score += containsWeight;
    }
  }

  scoreField(record.title, 50, 24);
  scoreField(record.category.label, 30, 14);
  scoreField(record.customFolder, 30, 14);
  scoreField(record.doctor, 28, 12);
  scoreField(record.facility, 24, 10);
  scoreField(record.testType, 28, 14);
  scoreField(record.notes, 16, 8);

  for (final tag in record.tags) {
    scoreField(tag, 20, 10);
  }
  for (final attachment in record.attachments) {
    scoreField(attachment.fileName, 32, 16);
    scoreField(attachment.ocrText, 18, 9);
  }

  return score;
}

final healthDocumentsProvider =
    StateNotifierProvider<HealthDocumentsController, HealthDocumentsState>(
  (ref) => HealthDocumentsController(),
);
