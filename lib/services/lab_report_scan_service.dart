import 'package:intl/intl.dart';

enum MedicalReportType {
  lab,
  ecg,
  imaging,
  prescription,
  consultation,
  unknown,
}

extension MedicalReportTypeLabel on MedicalReportType {
  String get label {
    switch (this) {
      case MedicalReportType.lab:
        return 'Lab Report';
      case MedicalReportType.ecg:
        return 'ECG / Heart Report';
      case MedicalReportType.imaging:
        return 'Imaging Report';
      case MedicalReportType.prescription:
        return 'Prescription';
      case MedicalReportType.consultation:
        return 'Consultation Note';
      case MedicalReportType.unknown:
        return 'General Medical Report';
    }
  }
}

class ReportInsight {
  const ReportInsight({
    required this.label,
    required this.value,
    required this.status,
    required this.explanation,
    this.unit = '',
  });

  final String label;
  final double value;
  final String unit;
  final String status;
  final String explanation;
}

class LabReportScanResult {
  const LabReportScanResult({
    required this.reportType,
    required this.reportTitle,
    required this.summary,
    required this.quickTake,
    required this.detectedDate,
    required this.detectedSource,
    required this.insights,
    required this.flags,
    required this.findings,
  });

  final MedicalReportType reportType;
  final String reportTitle;
  final String summary;
  final String quickTake;
  final String detectedDate;
  final String detectedSource;
  final List<ReportInsight> insights;
  final List<String> flags;
  final List<String> findings;
}

class LabReportScanService {
  const LabReportScanService();

  LabReportScanResult analyze({
    required String fileName,
    required String extractedText,
  }) {
    final normalized = extractedText.replaceAll('\r', ' ').trim();
    final lower = normalized.toLowerCase();
    final reportType = _detectReportType(lower, fileName.toLowerCase());
    final detectedDate = _extractDate(normalized);
    final detectedSource = _extractSource(normalized, reportType);

    switch (reportType) {
      case MedicalReportType.lab:
        return _analyzeLabReport(fileName, normalized, lower, detectedDate, detectedSource);
      case MedicalReportType.ecg:
        return _analyzeEcgReport(fileName, normalized, lower, detectedDate, detectedSource);
      case MedicalReportType.imaging:
        return _analyzeImagingReport(fileName, normalized, lower, detectedDate, detectedSource);
      case MedicalReportType.prescription:
        return _analyzePrescription(fileName, normalized, lower, detectedDate, detectedSource);
      case MedicalReportType.consultation:
        return _analyzeConsultation(fileName, normalized, lower, detectedDate, detectedSource);
      case MedicalReportType.unknown:
        return _analyzeGeneric(fileName, normalized, lower, detectedDate, detectedSource);
    }
  }

  LabReportScanResult _analyzeLabReport(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final insights = <ReportInsight>[];
    final flags = <String>[];

    void addMetric({
      required String label,
      required List<String> aliases,
      required String unit,
      required double? low,
      required double? high,
      required String explanation,
    }) {
      final value = _extractMetricValue(lower, aliases);
      if (value == null) return;

      var status = 'Within expected range';
      if (low != null && value < low) {
        status = 'Below range';
      } else if (high != null && value > high) {
        status = 'Above range';
      }

      insights.add(
        ReportInsight(
          label: label,
          value: value,
          unit: unit,
          status: status,
          explanation: explanation,
        ),
      );

      if (status != 'Within expected range') {
        flags.add('$label appears $status at $value $unit.');
      }
    }

    addMetric(
      label: 'Hemoglobin',
      aliases: const ['hemoglobin', 'haemoglobin', 'hb'],
      unit: 'g/dL',
      low: 12,
      high: 17.5,
      explanation: 'Hemoglobin helps indicate oxygen-carrying capacity and may reflect anemia or hydration patterns.',
    );
    addMetric(
      label: 'Total Cholesterol',
      aliases: const ['total cholesterol', 'cholesterol'],
      unit: 'mg/dL',
      low: null,
      high: 200,
      explanation: 'Cholesterol is often reviewed along with heart-risk history, diet, medication, and earlier lipid tests.',
    );
    addMetric(
      label: 'Glucose',
      aliases: const ['glucose', 'blood sugar', 'fasting glucose'],
      unit: 'mg/dL',
      low: 70,
      high: 100,
      explanation: 'Glucose is interpreted differently depending on fasting state, meals, diabetes history, and follow-up trends.',
    );
    addMetric(
      label: 'Creatinine',
      aliases: const ['creatinine'],
      unit: 'mg/dL',
      low: 0.6,
      high: 1.3,
      explanation: 'Creatinine is usually reviewed together with kidney function, hydration, and related renal markers.',
    );
    addMetric(
      label: 'Platelets',
      aliases: const ['platelet', 'platelets'],
      unit: '10^3/uL',
      low: 150,
      high: 450,
      explanation: 'Platelet values are interpreted with bleeding, clotting, infection, and full blood count context.',
    );
    addMetric(
      label: 'WBC',
      aliases: const ['wbc', 'white blood cell', 'white blood cells'],
      unit: '10^3/uL',
      low: 4,
      high: 11,
      explanation: 'White blood cell patterns can shift with infection, inflammation, stress, immune conditions, or treatment.',
    );

    final reportTitle = _buildTitle(fileName, normalized, reportType: MedicalReportType.lab, insights: insights);
    final quickTake = insights.isEmpty
        ? 'This looks like a lab report, but we could not confidently detect structured values yet.'
        : flags.isEmpty
            ? 'The detected lab values mostly look within broad reference expectations.'
            : 'Some detected lab markers may deserve follow-up or comparison with earlier tests.';
    final summary = insights.isEmpty
        ? 'We extracted text from what looks like a lab report, but the marker layout was not clear enough for structured reading yet.'
        : 'We detected ${insights.length} lab marker(s) from ${detectedSource == 'Not detected' ? 'the uploaded report' : detectedSource}. '
            '${flags.isEmpty ? 'No obvious abnormal patterns were found in the detected values.' : 'A few marker values may be outside broad reference expectations and should be reviewed clinically.'}';

    return LabReportScanResult(
      reportType: MedicalReportType.lab,
      reportTitle: reportTitle,
      summary: summary,
      quickTake: quickTake,
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: insights,
      flags: flags,
      findings: const <String>[],
    );
  }

  LabReportScanResult _analyzeEcgReport(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final flags = <String>[];
    final findings = <String>[];
    final keywords = <String, String>{
      'sinus rhythm': 'The report suggests sinus rhythm, which usually means the heartbeat is starting from the normal electrical origin.',
      'tachycardia': 'Tachycardia means the heart rate may be faster than expected.',
      'bradycardia': 'Bradycardia means the heart rate may be slower than expected.',
      'st elevation': 'ST elevation text should be reviewed urgently with a clinician because it can be clinically important.',
      'st depression': 'ST depression wording may indicate changes that deserve follow-up in the right clinical context.',
      'atrial fibrillation': 'Atrial fibrillation wording suggests an irregular rhythm pattern that needs proper medical interpretation.',
      'arrhythmia': 'Arrhythmia wording suggests the report noticed a rhythm abnormality or concern.',
      'abnormal ecg': 'The report appears to label the ECG as abnormal.',
    };

    for (final entry in keywords.entries) {
      if (lower.contains(entry.key)) {
        findings.add(entry.value);
        if (entry.key != 'sinus rhythm') {
          flags.add('The report text mentions "${entry.key}".');
        }
      }
    }

    final heartRate = _extractMetricValue(lower, const ['heart rate', 'hr', 'ventricular rate']);
    final insights = <ReportInsight>[
      if (heartRate != null)
        ReportInsight(
          label: 'Heart Rate',
          value: heartRate,
          unit: 'bpm',
          status: heartRate > 100
              ? 'Fast'
              : heartRate < 60
                  ? 'Slow'
                  : 'Typical range',
          explanation: 'Heart rate should be interpreted with symptoms, activity, medicines, and the final ECG impression.',
        ),
    ];
    if (heartRate != null && heartRate > 100) {
      flags.add('Detected heart rate may be elevated at ${heartRate.toStringAsFixed(0)} bpm.');
    } else if (heartRate != null && heartRate < 60) {
      flags.add('Detected heart rate may be low at ${heartRate.toStringAsFixed(0)} bpm.');
    }

    return LabReportScanResult(
      reportType: MedicalReportType.ecg,
      reportTitle: _buildTitle(fileName, normalized, reportType: MedicalReportType.ecg, insights: insights),
      summary: findings.isEmpty
          ? 'This appears to be an ECG-related report. We can read printed interpretation text, but we do not truly interpret waveform graphics themselves yet.'
          : 'This appears to be an ECG-related report. We found printed interpretation text that may describe rhythm, rate, or abnormalities, but waveform-based diagnosis still needs clinical review.',
      quickTake: findings.isEmpty
          ? 'We identified this as an ECG-style report, but there was limited interpretation text to summarize.'
          : 'We found ECG interpretation text that may help explain the rhythm report in simpler language.',
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: insights,
      flags: flags,
      findings: findings,
    );
  }

  LabReportScanResult _analyzeImagingReport(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final findings = <String>[];
    final flags = <String>[];
    final impression = _extractSection(normalized, const ['impression', 'conclusion', 'opinion']);
    final findingsSection = _extractSection(normalized, const ['findings']);

    if (impression.isNotEmpty) {
      findings.add('Impression: $impression');
    }
    if (findingsSection.isNotEmpty) {
      findings.add('Findings: $findingsSection');
    }
    if (lower.contains('fracture')) flags.add('The report text mentions fracture.');
    if (lower.contains('lesion')) flags.add('The report text mentions lesion.');
    if (lower.contains('mass')) flags.add('The report text mentions mass.');
    if (lower.contains('effusion')) flags.add('The report text mentions effusion.');
    if (lower.contains('infiltrate')) flags.add('The report text mentions infiltrate.');

    return LabReportScanResult(
      reportType: MedicalReportType.imaging,
      reportTitle: _buildTitle(fileName, normalized, reportType: MedicalReportType.imaging, insights: const []),
      summary: findings.isEmpty
          ? 'This looks like an imaging report. We can summarize written findings and impressions, but not the scan image itself.'
          : 'This looks like an imaging report. We summarized the written findings and impression text, which usually matters more than the image preview for understanding the result.',
      quickTake: findings.isEmpty
          ? 'We identified this as an imaging report, but there was limited structured text to summarize.'
          : 'We extracted written findings from the imaging report so the user can understand the result more quickly.',
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: const <ReportInsight>[],
      flags: flags,
      findings: findings,
    );
  }

  LabReportScanResult _analyzePrescription(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final findings = <String>[];
    final flags = <String>[];
    final medicineHints = <String>[];
    for (final token in normalized.split(RegExp(r'[\n,;]'))) {
      final line = token.trim();
      if (line.isEmpty) continue;
      if (RegExp(r'\b(tab|tablet|capsule|cap|syrup|drops|mg|ml)\b', caseSensitive: false).hasMatch(line)) {
        medicineHints.add(line);
      }
    }
    if (medicineHints.isNotEmpty) {
      findings.add('Possible medication lines detected: ${medicineHints.take(4).join(' | ')}');
    }
    if (lower.contains('once daily') || lower.contains('twice daily') || lower.contains('before food')) {
      findings.add('The prescription appears to include timing or dosage instructions.');
    }
    if (lower.contains('allergy')) flags.add('The text mentions allergy-related information.');

    return LabReportScanResult(
      reportType: MedicalReportType.prescription,
      reportTitle: _buildTitle(fileName, normalized, reportType: MedicalReportType.prescription, insights: const []),
      summary: 'This appears to be a prescription-style document. We can identify medicine and dosing text, but medicine safety should still be reviewed by a clinician or pharmacist.',
      quickTake: medicineHints.isEmpty
          ? 'We recognized this as a prescription-like report, but the medicine list is not fully clear yet.'
          : 'We found likely medicine and instruction lines to help the user read the prescription more easily.',
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: const <ReportInsight>[],
      flags: flags,
      findings: findings,
    );
  }

  LabReportScanResult _analyzeConsultation(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final findings = <String>[];
    final assessment = _extractSection(normalized, const ['assessment']);
    final plan = _extractSection(normalized, const ['plan']);
    final diagnosis = _extractSection(normalized, const ['diagnosis']);
    if (diagnosis.isNotEmpty) findings.add('Diagnosis: $diagnosis');
    if (assessment.isNotEmpty) findings.add('Assessment: $assessment');
    if (plan.isNotEmpty) findings.add('Plan: $plan');

    return LabReportScanResult(
      reportType: MedicalReportType.consultation,
      reportTitle: _buildTitle(fileName, normalized, reportType: MedicalReportType.consultation, insights: const []),
      summary: 'This appears to be a consultation or clinical-note style report. We focus on written assessment, diagnosis, and plan sections to make the note easier to understand.',
      quickTake: findings.isEmpty
          ? 'We recognized a consultation-style document, but the structured plan/assessment text is limited.'
          : 'We found clinical-note sections that can help the user understand the doctor’s written assessment and plan.',
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: const <ReportInsight>[],
      flags: const <String>[],
      findings: findings,
    );
  }

  LabReportScanResult _analyzeGeneric(
    String fileName,
    String normalized,
    String lower,
    String detectedDate,
    String detectedSource,
  ) {
    final findings = <String>[];
    if (lower.contains('impression')) findings.add('The document contains an "Impression" section.');
    if (lower.contains('conclusion')) findings.add('The document contains a "Conclusion" section.');
    if (lower.contains('diagnosis')) findings.add('The document contains diagnosis-related wording.');
    if (lower.contains('recommend')) findings.add('The document includes recommendations or next steps.');

    return LabReportScanResult(
      reportType: MedicalReportType.unknown,
      reportTitle: _buildTitle(fileName, normalized, reportType: MedicalReportType.unknown, insights: const []),
      summary: 'We extracted text from the uploaded medical report and tried to identify the most important written sections, but the report type was not fully clear.',
      quickTake: 'The scanner can still help the user read the report text, even when the exact report category is unclear.',
      detectedDate: detectedDate,
      detectedSource: detectedSource,
      insights: const <ReportInsight>[],
      flags: const <String>[],
      findings: findings,
    );
  }

  MedicalReportType _detectReportType(String lowerText, String lowerFileName) {
    final source = '$lowerFileName $lowerText';
    if (source.contains('ecg') || source.contains('ekg') || source.contains('electrocardiogram')) {
      return MedicalReportType.ecg;
    }
    if (source.contains('mri') ||
        source.contains('ct scan') ||
        source.contains('x-ray') ||
        source.contains('ultrasound') ||
        source.contains('radiology') ||
        source.contains('scan report')) {
      return MedicalReportType.imaging;
    }
    if (source.contains('prescription') || source.contains('rx') || source.contains('tablet') || source.contains('capsule')) {
      return MedicalReportType.prescription;
    }
    if (source.contains('consultation') ||
        source.contains('visit summary') ||
        source.contains('assessment') ||
        source.contains('follow up')) {
      return MedicalReportType.consultation;
    }
    if (source.contains('lab') ||
        source.contains('pathology') ||
        source.contains('diagnostic') ||
        source.contains('hemoglobin') ||
        source.contains('cholesterol') ||
        source.contains('glucose') ||
        source.contains('creatinine') ||
        source.contains('wbc')) {
      return MedicalReportType.lab;
    }
    return MedicalReportType.unknown;
  }

  double? _extractMetricValue(String text, List<String> aliases) {
    for (final alias in aliases) {
      final escapedAlias = RegExp.escape(alias);
      final patterns = <RegExp>[
        RegExp('$escapedAlias\\s*[:\\-]?\\s*(\\d+(?:\\.\\d+)?)', caseSensitive: false),
        RegExp('$escapedAlias[^\\n\\r\\d]{0,18}(\\d+(?:\\.\\d+)?)', caseSensitive: false),
      ];
      for (final pattern in patterns) {
        final match = pattern.firstMatch(text);
        if (match != null) {
          return double.tryParse(match.group(1) ?? '');
        }
      }
    }
    return null;
  }

  String _extractDate(String text) {
    final match = RegExp(r'(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4})').firstMatch(text);
    if (match == null) return 'Not detected';
    final raw = match.group(1)!;
    for (final pattern in const <String>['dd/MM/yyyy', 'MM/dd/yyyy', 'dd-MM-yyyy', 'MM-dd-yyyy', 'dd/MM/yy', 'MM/dd/yy']) {
      try {
        return DateFormat('dd MMM yyyy').format(DateFormat(pattern).parseStrict(raw));
      } catch (_) {}
    }
    return raw;
  }

  String _extractSource(String text, MedicalReportType reportType) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    for (final line in lines.take(8)) {
      final lower = line.toLowerCase();
      if (lower.contains('lab') ||
          lower.contains('diagnostic') ||
          lower.contains('pathology') ||
          lower.contains('clinic') ||
          lower.contains('hospital') ||
          lower.contains('center') ||
          lower.contains('centre')) {
        return line;
      }
    }
    return reportType.label;
  }

  String _extractSection(String text, List<String> sectionNames) {
    for (final sectionName in sectionNames) {
      final match = RegExp('$sectionName\\s*[:\\-]?\\s*(.{0,220})', caseSensitive: false).firstMatch(text);
      if (match != null) {
        final section = (match.group(1) ?? '').trim();
        if (section.isNotEmpty) return section;
      }
    }
    return '';
  }

  String _buildTitle(
    String fileName,
    String text, {
    required MedicalReportType reportType,
    required List<ReportInsight> insights,
  }) {
    if (insights.isNotEmpty) {
      return '${insights.first.label} ${reportType.label}';
    }
    final firstLine = text
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty && line.length <= 70, orElse: () => '');
    if (firstLine.isNotEmpty && !firstLine.toLowerCase().endsWith('.jpg')) {
      return firstLine;
    }
    final cleaned = fileName.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), '').replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    return cleaned.isEmpty ? reportType.label : cleaned;
  }
}

