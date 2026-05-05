import 'dart:io';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/lab_report_scan_service.dart';
import '../../../services/medical_report_ai_service.dart';

class LabReportScanScreen extends StatefulWidget {
  const LabReportScanScreen({super.key});

  @override
  State<LabReportScanScreen> createState() => _LabReportScanScreenState();
}

class _LabReportScanScreenState extends State<LabReportScanScreen> {
  final TextEditingController _extractedTextController = TextEditingController();
  final LabReportScanService _scanService = const LabReportScanService();
  final MedicalReportAiService _aiService = MedicalReportAiService();

  String _selectedFileName = '';
  String _selectedFilePath = '';
  Uint8List? _selectedFileBytes;
  String? _selectedMimeType;
  bool _isBusy = false;
  bool _isAiBusy = false;
  LabReportScanResult? _result;
  MedicalReportAiResult? _aiResult;
  List<MedicalReportAiHistoryItem> _history = const <MedicalReportAiHistoryItem>[];
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _extractedTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Medical Report Scanner',
            subtitle: 'Upload lab reports, ECG reports, imaging notes, prescriptions, or consultation documents and get a simpler explanation.',
          ),
          const SizedBox(height: 14),
          _uploadCard(),
          const SizedBox(height: 14),
          _extractedTextCard(),
          const SizedBox(height: 14),
          _analysisCard(),
          const SizedBox(height: 14),
          _aiAnalysisCard(),
          const SizedBox(height: 14),
          _historyCard(),
        ],
      ),
    );
  }

  Future<void> _loadHistory() async {
    final items = await _aiService.loadHistory();
    if (!mounted) return;
    setState(() {
      _history = items;
    });
  }

  Widget _uploadCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add and Scan Report',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Use camera, gallery, or a document file. We will extract text where possible, detect the report type, and explain the result in simpler terms.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _isBusy ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
              OutlinedButton.icon(
                onPressed: _isBusy ? null : () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Gallery'),
              ),
              OutlinedButton.icon(
                onPressed: _isBusy ? null : _pickDocument,
                icon: const Icon(Icons.attach_file_outlined),
                label: const Text('Document'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_selectedFileName.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FBF8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.sage200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_selectedFileName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (_status != null) ...[
                    const SizedBox(height: 6),
                    Text(_status!, style: const TextStyle(color: AppColors.sage700)),
                  ],
                  if (_selectedFilePath.isNotEmpty && !_isWebLike())
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _inlinePreview(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _extractedTextCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Extracted Report Text',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'You can review and edit the extracted text before analysis if some lines need cleanup.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _extractedTextController,
            maxLines: 14,
            decoration: const InputDecoration(
              hintText: 'Report text will appear here after upload or scan.',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _isBusy ? null : _runAnalysis,
                  icon: _isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Analyze Report'),
                ),
                OutlinedButton.icon(
                  onPressed: _isAiBusy ? null : _runAiAnalysis,
                  icon: _isAiBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.psychology_outlined),
                  label: const Text('Analyze with AI'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiAnalysisCard() {
    final result = _aiResult;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI Medical Report Analysis',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _aiService.isConfigured
                ? 'This section uses your configured AI backend to produce a richer explanation of the uploaded report.'
                : 'Configure an AI backend to unlock richer medical report analysis from extracted report text.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 12),
          if (!_aiService.isConfigured)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6EB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1D3A8)),
              ),
              child: const Text(
                'Set MEDICAL_REPORT_AI_BASE_URL for your backend endpoint. Optional: set MEDICAL_REPORT_AI_BEARER for protected development access.',
                style: TextStyle(color: AppColors.sage700),
              ),
            )
          else if (result == null)
            const Text(
              'Run AI analysis to get a better report summary, abnormal item explanation, suggested next steps, and useful doctor questions.',
              style: TextStyle(color: AppColors.sage700),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('AI type: ${result.reportType}'),
                _chip('Abnormal items: ${result.abnormalItems.length}'),
                _chip('Trend highlights: ${result.trendHighlights.length}'),
                _chip('Questions: ${result.doctorQuestions.length}'),
              ],
            ),
            const SizedBox(height: 12),
            Text(result.summary, style: const TextStyle(color: AppColors.sage700, height: 1.45)),
            if (result.comparisonSummary.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Comparison With Older Reports', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(result.comparisonSummary, style: const TextStyle(color: AppColors.sage700, height: 1.45)),
            ],
            if (result.trendHighlights.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Abnormal Trends', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final trend in result.trendHighlights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('- $trend', style: const TextStyle(color: AppColors.danger)),
                ),
            ],
            if (result.findings.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('AI Findings', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final finding in result.findings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('- $finding', style: const TextStyle(color: AppColors.sage700)),
                ),
            ],
            if (result.abnormalItems.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Abnormal Items', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final item in result.abnormalItems)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.sage200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                          Text(item.status, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${item.value} ${item.unit}'.trim(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(item.meaning, style: const TextStyle(color: AppColors.sage700)),
                    ],
                  ),
                ),
            ],
            if (result.recommendations.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Patient-Friendly Next Steps', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final step in result.recommendations)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('- $step', style: const TextStyle(color: AppColors.sage700)),
                ),
            ],
            if (result.doctorQuestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Questions To Ask The Doctor', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final question in result.doctorQuestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('- $question', style: const TextStyle(color: AppColors.sage700)),
                ),
            ],
            const SizedBox(height: 12),
            Text(result.safetyNote, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _historyCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Earlier AI Report History',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'These earlier reports are used to compare current findings and highlight meaningful trends over time.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 12),
          if (_history.isEmpty)
            const Text(
              'No earlier AI-analyzed reports yet.',
              style: TextStyle(color: AppColors.sage700),
            )
          else
            for (final item in _history.take(5))
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FBF8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.sage200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.fileName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      '${item.result.reportType} | ${DateFormat('dd MMM yyyy, hh:mm a').format(item.createdAt)}',
                      style: const TextStyle(color: AppColors.sage600, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Text(item.result.summary, style: const TextStyle(color: AppColors.sage700, height: 1.35)),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _analysisCard() {
    final result = _result;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Report Understanding',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (result == null)
            const Text(
              'Upload a medical report and run analysis to see the detected report type, plain-language summary, findings, and important flags.',
              style: TextStyle(color: AppColors.sage700),
            )
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE7F7EF), Color(0xFFF7FBF8), Color(0xFFE8F1FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.sage200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.reportTitle, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(result.quickTake, style: const TextStyle(color: AppColors.sage700, height: 1.4)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip('Type: ${result.reportType.label}'),
                      _chip('Date: ${result.detectedDate}'),
                      _chip('Source: ${result.detectedSource}'),
                      _chip('Insights: ${result.insights.length}'),
                      _chip('Flags: ${result.flags.length}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(result.summary, style: const TextStyle(color: AppColors.sage700, height: 1.45)),
            const SizedBox(height: 14),
            if (result.flags.isNotEmpty) ...[
              const Text('Attention Points', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final flag in result.flags)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('- $flag', style: const TextStyle(color: AppColors.danger)),
                ),
              const SizedBox(height: 12),
            ],
            if (result.findings.isNotEmpty) ...[
              const Text('Detected Findings', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              for (final finding in result.findings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('- $finding', style: const TextStyle(color: AppColors.sage700)),
                ),
              const SizedBox(height: 12),
            ],
            const Text('Detected Insights', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (result.insights.isEmpty)
              const Text(
                'No structured insights were confidently extracted yet. You can refine the extracted text and run analysis again.',
                style: TextStyle(color: AppColors.sage700),
              )
            else
              for (final metric in result.insights) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.sage200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(metric.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: metric.status == 'Within expected range'
                                  ? const Color(0xFFEAF8EF)
                                  : const Color(0xFFFFF0F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              metric.status,
                              style: TextStyle(
                                color: metric.status == 'Within expected range' ? AppColors.sage700 : AppColors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${metric.value} ${metric.unit}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(metric.explanation, style: const TextStyle(color: AppColors.sage700, height: 1.35)),
                    ],
                  ),
                ),
              ],
            const SizedBox(height: 6),
            const Text(
              'This interpretation is informational only and should not replace a doctor’s review.',
              style: TextStyle(color: AppColors.sage600, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Text(label, style: const TextStyle(color: AppColors.sage700, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _inlinePreview() {
    final lower = _selectedFileName.toLowerCase();
    if (!(lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.bmp'))) {
      return const SizedBox.shrink();
    }

    final file = File(_selectedFilePath);
    if (!file.existsSync()) {
      return const Text('Preview unavailable for this file right now.', style: TextStyle(color: AppColors.sage700));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        file,
        height: 220,
        width: double.infinity,
        fit: BoxFit.contain,
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _isBusy = true;
      _status = 'Scanning image for report text...';
    });

    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: source);
      if (file == null) {
        setState(() {
          _isBusy = false;
          _status = null;
        });
        return;
      }

      final fileBytes = await file.readAsBytes();
      final ocrText = await _readOcrText(file.path);
      setState(() {
        _selectedFileName = file.name;
        _selectedFilePath = file.path;
        _selectedFileBytes = fileBytes;
        _selectedMimeType = _guessMimeType(file.name);
        _extractedTextController.text = ocrText.isEmpty ? file.name : ocrText;
        _status = 'Image loaded. Review the extracted text and analyze the report.';
        _isBusy = false;
        _result = null;
        _aiResult = null;
      });
    } catch (_) {
      setState(() {
        _isBusy = false;
        _status = 'Unable to read this image right now.';
      });
    }
  }

  Future<void> _pickDocument() async {
    setState(() {
      _isBusy = true;
      _status = 'Reading selected report...';
    });

    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: false, withData: true);
      if (result == null || result.files.isEmpty) {
        setState(() {
          _isBusy = false;
          _status = null;
        });
        return;
      }

      final picked = result.files.first;
      final extractedText = await _readDocumentText(
        path: picked.path,
        fileName: picked.name,
        bytes: picked.bytes,
      );

      setState(() {
        _selectedFileName = picked.name;
        _selectedFilePath = picked.path ?? '';
        _selectedFileBytes = picked.bytes;
        _selectedMimeType = _guessMimeType(picked.name);
        _extractedTextController.text = extractedText.isEmpty ? picked.name : extractedText;
        _status = 'Document loaded. Review the extracted text and analyze the report.';
        _isBusy = false;
        _result = null;
        _aiResult = null;
      });
    } catch (_) {
      setState(() {
        _isBusy = false;
        _status = 'Unable to read this document right now.';
      });
    }
  }

  Future<void> _runAnalysis() async {
    final text = _extractedTextController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload a report or paste report text before analysis.')),
      );
      return;
    }

    setState(() {
      _result = _scanService.analyze(
        fileName: _selectedFileName.isEmpty ? 'Medical Report' : _selectedFileName,
        extractedText: text,
      );
      _status = 'Analysis ready. Review the plain-language summary below.';
    });
  }

  Future<void> _runAiAnalysis() async {
    final text = _extractedTextController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload a report or paste report text before AI analysis.')),
      );
      return;
    }
    if (!_aiService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI backend is not configured yet.')),
      );
      return;
    }

    setState(() {
      _isAiBusy = true;
      _status = 'Running AI medical report analysis...';
    });

    try {
      await _aiService.checkHealth();
      final result = await _aiService.analyzeReport(
        fileName: _selectedFileName.isEmpty ? 'Medical Report' : _selectedFileName,
        extractedText: text,
        imageBase64: _selectedFileBytes == null ? null : base64Encode(_selectedFileBytes!),
        mimeType: _selectedMimeType,
      );
      setState(() {
        _aiResult = result;
        _isAiBusy = false;
        _status = 'AI analysis ready.';
      });
      await _loadHistory();
    } catch (e) {
      setState(() {
        _isAiBusy = false;
        _status = 'AI analysis failed.';
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<String> _readOcrText(String path) async {
    try {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final image = InputImage.fromFilePath(path);
      final result = await recognizer.processImage(image);
      await recognizer.close();
      return result.text;
    } catch (_) {
      return '';
    }
  }

  Future<String> _readDocumentText({
    required String? path,
    required String fileName,
    required Uint8List? bytes,
  }) async {
    final lower = fileName.toLowerCase();
    try {
      if (path != null &&
          (lower.endsWith('.txt') || lower.endsWith('.csv') || lower.endsWith('.json'))) {
        return await File(path).readAsString();
      }
      if (bytes != null &&
          (lower.endsWith('.txt') || lower.endsWith('.csv') || lower.endsWith('.json'))) {
        return String.fromCharCodes(bytes);
      }
    } catch (_) {}
    return fileName;
  }

  bool _isWebLike() => kIsWeb;

  String _guessMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    return 'application/octet-stream';
  }
}
