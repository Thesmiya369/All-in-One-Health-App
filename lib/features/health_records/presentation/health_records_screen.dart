import 'dart:io';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_documents_service.dart';

enum ReportRange { weekly, monthly }

class HealthRecordsScreen extends ConsumerStatefulWidget {
  const HealthRecordsScreen({super.key});

  @override
  ConsumerState<HealthRecordsScreen> createState() => _HealthRecordsScreenState();
}

class _HealthRecordsScreenState extends ConsumerState<HealthRecordsScreen> {
  ReportRange _reportRange = ReportRange.monthly;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(healthDocumentsProvider);
    final controller = ref.read(healthDocumentsProvider.notifier);
    final filteredRecords = state.filteredRecords;
    final reportRecords = _filterByRange(filteredRecords, _reportRange);
    final grouped = _groupByCategory(filteredRecords);
    final customGrouped = _groupByCustomFolder(filteredRecords, state.customFolders);
    final matchedCategories = HealthRecordCategory.values.where((category) {
      return (grouped[category] ?? const <HealthDocumentRecord>[]).isNotEmpty;
    }).toList();
    final reportSummary = _buildReportSummary(reportRecords);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Health Records and Reports',
            subtitle: 'Search, upload, organize, and analyze every health document in one place.',
          ),
          const SizedBox(height: 14),
          _searchAndFilter(state, filteredRecords, matchedCategories),
          const SizedBox(height: 14),
          _addRecordCard(),
          const SizedBox(height: 14),
          _categoryFolders(grouped, customGrouped, state),
          const SizedBox(height: 14),
          _reportsSection(reportSummary),
          const SizedBox(height: 14),
          _exportSection(controller),
        ],
      ),
    );
  }

  Widget _searchAndFilter(
    HealthDocumentsState state,
    List<HealthDocumentRecord> filteredRecords,
    List<HealthRecordCategory> matchedCategories,
  ) {
    final activeQuery = state.query.trim();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Searchable Health Records',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) => ref.read(healthDocumentsProvider.notifier).setQuery(value),
            decoration: const InputDecoration(
              labelText: 'Quick find by keyword, doctor, test type, or OCR text',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: state.categoryFilter == null,
                onSelected: (_) => ref.read(healthDocumentsProvider.notifier).setCategoryFilter(null),
              ),
              for (final category in HealthRecordCategory.values)
                ChoiceChip(
                  label: Text(category.label),
                  selected: state.categoryFilter == category,
                  onSelected: (_) => ref.read(healthDocumentsProvider.notifier).setCategoryFilter(category),
                ),
            ],
          ),
          if (activeQuery.isNotEmpty) ...[
            const SizedBox(height: 14),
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
                  Text(
                    filteredRecords.isEmpty
                        ? 'No direct matches found'
                        : '${filteredRecords.length} matching record(s) found in ${matchedCategories.length} folder(s)',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.sage700),
                  ),
                  if (matchedCategories.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in matchedCategories)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.sage200),
                            ),
                            child: Text(
                              '${category.label} (${filteredRecords.where((record) => record.category == category).length})',
                              style: const TextStyle(color: AppColors.sage700, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (activeQuery.isNotEmpty && filteredRecords.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Top Matches',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (final record in filteredRecords.take(5)) ...[
              _RecordTile(record: record),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  Widget _addRecordCard() {
    return GlassCard(
      color: const Color(0xFFF7FBF8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Record',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Upload documents, photos, or scanned reports and place them in the right medical category.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => _showRecordSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Add Record'),
          ),
        ],
      ),
    );
  }

  Widget _categoryFolders(
    Map<HealthRecordCategory, List<HealthDocumentRecord>> grouped,
    Map<String, List<HealthDocumentRecord>> customGrouped,
    HealthDocumentsState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Category Folders',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            IconButton.filledTonal(
              onPressed: () => _showCreateFolderDialog(context),
              icon: const Icon(Icons.add),
              tooltip: 'Create custom folder',
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final category in HealthRecordCategory.values) ...[
          GlassCard(
            child: ExpansionTile(
              initiallyExpanded:
                  state.query.trim().isNotEmpty ? (grouped[category]?.isNotEmpty ?? false) : state.categoryFilter == category,
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 10),
              title: Text(category.label, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${grouped[category]?.length ?? 0} record(s) organized by timeline',
                style: const TextStyle(color: AppColors.sage600, fontSize: 12),
              ),
              children: [
                if ((grouped[category] ?? const <HealthDocumentRecord>[]).isEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      state.query.trim().isEmpty
                          ? 'No records saved in this category yet.'
                          : 'No matching records in this category.',
                      style: const TextStyle(color: AppColors.sage600),
                    ),
                  ),
                for (final record in grouped[category] ?? const <HealthDocumentRecord>[]) ...[
                  _RecordTile(record: record),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (state.customFolders.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Custom Folders',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final folder in state.customFolders) ...[
            GlassCard(
              child: ExpansionTile(
                initiallyExpanded:
                    state.query.trim().isNotEmpty ? (customGrouped[folder]?.isNotEmpty ?? false) : false,
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 10),
                title: Text(folder, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${customGrouped[folder]?.length ?? 0} record(s) in this custom folder',
                  style: const TextStyle(color: AppColors.sage600, fontSize: 12),
                ),
                trailing: IconButton(
                  onPressed: () => ref.read(healthDocumentsProvider.notifier).removeCustomFolder(folder),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete folder',
                ),
                children: [
                  if ((customGrouped[folder] ?? const <HealthDocumentRecord>[]).isEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.query.trim().isEmpty
                            ? 'No records saved in this custom folder yet.'
                            : 'No matching records in this custom folder.',
                        style: const TextStyle(color: AppColors.sage600),
                      ),
                    ),
                  for (final record in customGrouped[folder] ?? const <HealthDocumentRecord>[]) ...[
                    _RecordTile(record: record),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  Widget _reportsSection(_ReportSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Reports',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            SegmentedButton<ReportRange>(
              segments: const [
                ButtonSegment(value: ReportRange.weekly, label: Text('Weekly')),
                ButtonSegment(value: ReportRange.monthly, label: Text('Monthly')),
              ],
              selected: <ReportRange>{_reportRange},
              onSelectionChanged: (value) {
                setState(() {
                  _reportRange = value.first;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE6F6EE), Color(0xFFF7FBF8), Color(0xFFEAF3FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.sage200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.insights_outlined, color: AppColors.sage700, size: 28),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _reportRange == ReportRange.monthly ? 'Monthly Health Snapshot' : 'Weekly Health Snapshot',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.periodLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                summary.header,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _reportMetric('Records', summary.recordsCount.toString(), 'documents in range'),
                  _reportMetric('Doctors', summary.distinctDoctors.toString(), 'consulted'),
                  _reportMetric('Labs', summary.labCount.toString(), 'tests tracked'),
                  _reportMetric('Uploads', '${summary.imageCount}/${summary.documentCount}', 'images/docs'),
                  _reportMetric('Coverage', summary.coverageScore, 'record completeness'),
                  _reportMetric('Momentum', summary.momentumLabel, 'recent pattern'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reportMetric(String label, String value, String note) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
          const SizedBox(height: 4),
          Text(note, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _summaryChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Text(
        label,
        style: const TextStyle(color: AppColors.sage700, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _exportSection(HealthDocumentsController controller) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Export Options', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(
            'Export raw records together with visual summaries in CSV, Excel, or PDF.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final path = await controller.exportCsv();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV exported: $path')));
                },
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Export CSV'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final path = await controller.exportExcel();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel exported: $path')));
                },
                icon: const Icon(Icons.grid_on_outlined),
                label: const Text('Export Excel'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await controller.exportPdf();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PDF preview opened for export or print.')),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Export PDF'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showRecordSheet(
    BuildContext context, {
    HealthDocumentRecord? existing,
  }) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final doctorController = TextEditingController(text: existing?.doctor ?? '');
    final facilityController = TextEditingController(text: existing?.facility ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    final testTypeController = TextEditingController(text: existing?.testType ?? '');
    final customFolderController = TextEditingController(text: existing?.customFolder ?? '');
    final numericDrafts = (existing?.numericEntries.isNotEmpty ?? false)
        ? existing!.numericEntries
            .map(
              (entry) => _NumericEntryDraft(
                label: entry.label,
                value: entry.value?.toString() ?? '',
                unit: entry.unit,
                referenceRange: entry.referenceRange,
              ),
            )
            .toList()
        : <_NumericEntryDraft>[
            _NumericEntryDraft(
              value: existing?.numericValue?.toString() ?? '',
              unit: existing?.numericUnit ?? '',
            ),
          ];

    var category = existing?.category ?? HealthRecordCategory.labReports;
    final attachments = <HealthAttachment>[...(existing?.attachments ?? const <HealthAttachment>[])];
    final recordedAt = existing?.recordedAt ?? DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final config = _formConfigFor(category);

            Future<void> pickImage(ImageSource source) async {
              final picker = ImagePicker();
              final files = source == ImageSource.gallery
                  ? await picker.pickMultiImage()
                  : <XFile?>[await picker.pickImage(source: source)];
              for (final file in files.whereType<XFile>()) {
                final fileBytes = await file.readAsBytes();
                final storedPath = await _storeAttachmentFile(
                  sourcePath: file.path,
                  originalName: file.name,
                  bytes: fileBytes,
                );
                setSheetState(() {
                  attachments.add(
                    HealthAttachment(
                      id: 'att-${DateTime.now().microsecondsSinceEpoch}',
                      path: storedPath,
                      fileName: file.name,
                      type: HealthAttachmentType.image,
                      ocrText: '',
                      inlineDataBase64: base64Encode(fileBytes),
                    ),
                  );
                });
              }
            }

            Future<void> pickDocument() async {
              final result = await FilePicker.platform.pickFiles(allowMultiple: true);
              if (result == null || result.files.isEmpty) return;
              for (final picked in result.files) {
                if ((picked.path == null || picked.path!.isEmpty) && (picked.bytes == null || picked.bytes!.isEmpty)) {
                  continue;
                }
                final storedPath = await _storeAttachmentFile(
                  sourcePath: picked.path ?? '',
                  originalName: picked.name,
                  bytes: picked.bytes,
                );
                setSheetState(() {
                  final detectedType =
                      _isImagePath(storedPath) || _isImagePath(picked.name) ? HealthAttachmentType.image : HealthAttachmentType.document;
                  attachments.add(
                    HealthAttachment(
                      id: 'att-${DateTime.now().microsecondsSinceEpoch}',
                      path: storedPath,
                      fileName: picked.name,
                      type: detectedType,
                      ocrText: '',
                      inlineDataBase64: picked.bytes == null || picked.bytes!.isEmpty ? '' : base64Encode(picked.bytes!),
                    ),
                  );
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      existing == null ? 'Add Health Record' : 'Edit Health Record',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<HealthRecordCategory>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final c in HealthRecordCategory.values) DropdownMenuItem(value: c, child: Text(c.label)),
                      ],
                      onChanged: (value) {
                        setSheetState(() {
                          category = value ?? category;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: customFolderController,
                      decoration: InputDecoration(
                        labelText: 'Custom Category / Folder (optional)',
                        suffixIcon: IconButton(
                          onPressed: () async {
                            final name = customFolderController.text.trim();
                            if (name.isEmpty) return;
                            await ref.read(healthDocumentsProvider.notifier).addCustomFolder(name);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$name added to custom folders.')),
                              );
                            }
                          },
                          icon: const Icon(Icons.add),
                        ),
                      ),
                    ),
                    if (ref.watch(healthDocumentsProvider).customFolders.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final folder in ref.watch(healthDocumentsProvider).customFolders)
                            ChoiceChip(
                              label: Text(folder),
                              selected: customFolderController.text.trim() == folder,
                              onSelected: (_) {
                                setSheetState(() {
                                  customFolderController.text = folder;
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: '${config.titleLabel} *',
                        helperText: 'Required',
                        prefixIcon: const Icon(Icons.description_outlined),
                      ),
                    ),
                    if (config.showDoctor) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: doctorController,
                        decoration: InputDecoration(
                          labelText: config.doctorLabel,
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                      ),
                    ],
                    if (config.showFacility) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: facilityController,
                        decoration: InputDecoration(
                          labelText: config.facilityLabel,
                          prefixIcon: const Icon(Icons.local_hospital_outlined),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      existing == null
                          ? 'Date & Time will be saved automatically as ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}'
                          : 'Recorded on ${DateFormat('dd MMM yyyy, hh:mm a').format(recordedAt)}',
                      style: const TextStyle(color: AppColors.sage700),
                    ),
                    if (config.showTestType) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: testTypeController,
                        decoration: InputDecoration(
                          labelText: config.testTypeLabel,
                          prefixIcon: const Icon(Icons.science_outlined),
                        ),
                      ),
                    ],
                    if (config.showNumericValue) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Numeric Results',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setSheetState(() {
                                numericDrafts.add(_NumericEntryDraft());
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            tooltip: 'Add another result',
                          ),
                        ],
                      ),
                      for (var i = 0; i < numericDrafts.length; i++) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7FBF8),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.sage200),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: numericDrafts[i].labelController,
                                      decoration: const InputDecoration(labelText: 'Label / Test name'),
                                    ),
                                  ),
                                  if (numericDrafts.length > 1)
                                    IconButton(
                                      onPressed: () {
                                        setSheetState(() {
                                          final removed = numericDrafts.removeAt(i);
                                          removed.dispose();
                                        });
                                      },
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: numericDrafts[i].valueController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(labelText: 'Numeric value'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: numericDrafts[i].unitController,
                                      decoration: const InputDecoration(labelText: 'Unit'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: numericDrafts[i].rangeController,
                                decoration: const InputDecoration(labelText: 'Reference range'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: InputDecoration(labelText: config.notesLabel),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Photo'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Image'),
                        ),
                        OutlinedButton.icon(
                          onPressed: pickDocument,
                          icon: const Icon(Icons.attach_file_outlined),
                          label: const Text('Document'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (attachments.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Attachments', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          for (final att in attachments)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                '- ${att.fileName}',
                                style: const TextStyle(color: AppColors.sage700),
                              ),
                            ),
                        ],
                      ),
                    if (attachments.isNotEmpty)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            setSheetState(() {
                              attachments.clear();
                            });
                          },
                          icon: const Icon(Icons.layers_clear_outlined),
                          label: const Text('Clear Attachments'),
                        ),
                      ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Title is required.')),
                            );
                            return;
                          }
                          final numericEntries = numericDrafts
                              .map((draft) => draft.toEntry())
                              .whereType<HealthNumericEntry>()
                              .toList();
                          final primaryEntry = numericEntries.isNotEmpty ? numericEntries.first : null;
                          final nextRecord = HealthDocumentRecord(
                            id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                            title: title,
                            category: category,
                            recordedAt: existing?.recordedAt ?? DateTime.now(),
                            customFolder: customFolderController.text.trim(),
                            doctor: doctorController.text.trim(),
                            facility: facilityController.text.trim(),
                            notes: notesController.text.trim(),
                            testType: testTypeController.text.trim(),
                            numericValue: primaryEntry?.value,
                            numericUnit: primaryEntry?.unit ?? '',
                            numericEntries: numericEntries,
                            attachments: attachments,
                            tags: _buildTagsFromText(title, notesController.text),
                          );
                          if (existing == null) {
                            await ref.read(healthDocumentsProvider.notifier).addRecord(nextRecord);
                          } else {
                            await ref.read(healthDocumentsProvider.notifier).updateRecord(nextRecord);
                          }
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Text(existing == null ? 'Save Record' : 'Update Record'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    customFolderController.dispose();
    for (final draft in numericDrafts) {
      draft.dispose();
    }
  }

  List<String> _buildTagsFromText(String title, String notes) {
    final text = '$title $notes'.toLowerCase();
    final tokens = text.split(RegExp(r'[^a-z0-9]+')).where((e) => e.length > 3).toSet().toList();
    return tokens.take(8).toList();
  }

  Map<HealthRecordCategory, List<HealthDocumentRecord>> _groupByCategory(List<HealthDocumentRecord> records) {
    final grouped = <HealthRecordCategory, List<HealthDocumentRecord>>{};
    for (final category in HealthRecordCategory.values) {
      grouped[category] = records.where((record) => record.category == category).toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    }
    return grouped;
  }

  Map<String, List<HealthDocumentRecord>> _groupByCustomFolder(
    List<HealthDocumentRecord> records,
    List<String> customFolders,
  ) {
    final grouped = <String, List<HealthDocumentRecord>>{};
    for (final folder in customFolders) {
      grouped[folder] = records.where((record) => record.customFolder == folder).toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    }
    return grouped;
  }

  Future<void> _showCreateFolderDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Custom Folder'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Folder name',
              hintText: 'Example: Cardiology follow-ups',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                await ref.read(healthDocumentsProvider.notifier).addCustomFolder(name);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  List<HealthDocumentRecord> _filterByRange(List<HealthDocumentRecord> records, ReportRange range) {
    final now = DateTime.now();
    final cutoff =
        range == ReportRange.weekly ? now.subtract(const Duration(days: 7)) : now.subtract(const Duration(days: 30));
    return records.where((record) => record.recordedAt.isAfter(cutoff)).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  _ReportSummary _buildReportSummary(List<HealthDocumentRecord> records) {
    final now = DateTime.now();
    final periodStart =
        _reportRange == ReportRange.weekly ? now.subtract(const Duration(days: 7)) : now.subtract(const Duration(days: 30));

    if (records.isEmpty) {
      return _ReportSummary.empty(
        periodLabel: '${DateFormat('dd MMM').format(periodStart)} - ${DateFormat('dd MMM yyyy').format(now)}',
      );
    }

    final distinctDoctors = records.map((e) => e.doctor.trim()).where((e) => e.isNotEmpty).toSet().length;
    final labCount = records.where((e) => e.category == HealthRecordCategory.labReports).length;
    final imageCount = records.expand((e) => e.attachments).where((e) => e.type == HealthAttachmentType.image).length;
    final documentCount =
        records.expand((e) => e.attachments).where((e) => e.type == HealthAttachmentType.document).length;
    final completionCount = records.where((e) {
      return e.doctor.trim().isNotEmpty ||
          e.facility.trim().isNotEmpty ||
          e.testType.trim().isNotEmpty ||
          e.numericValue != null ||
          e.notes.trim().isNotEmpty;
    }).length;
    final trendPoints = records
        .where((e) => e.numericValue != null)
        .map((e) => HealthTrendPoint(e.recordedAt, e.numericValue!))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final categoryCounts = <HealthRecordCategory, int>{};
    for (final record in records) {
      categoryCounts.update(record.category, (value) => value + 1, ifAbsent: () => 1);
    }
    final busiestCategory = categoryCounts.entries.isEmpty
        ? null
        : (categoryCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first;
    final latestRecord = records.reduce((a, b) => a.recordedAt.isAfter(b.recordedAt) ? a : b);
    final earliestRecord = records.reduce((a, b) => a.recordedAt.isBefore(b.recordedAt) ? a : b);
    final attachmentsCount = imageCount + documentCount;
    final completenessRatio = records.isEmpty ? 0 : completionCount / records.length;
    final coverageScore = completenessRatio >= 0.85
        ? 'Strong'
        : completenessRatio >= 0.6
            ? 'Good'
            : 'Growing';

    final insights = <String>[
      'You stored ${records.length} health record(s) in this reporting window.',
      if (busiestCategory != null)
        '${busiestCategory.key.label} is your most active category with ${busiestCategory.value} record(s).',
      if (distinctDoctors > 0) 'You consulted $distinctDoctors doctor(s) during this period.',
      if (labCount > 0) 'There are $labCount lab-related record(s) available for comparison.',
      if (imageCount + documentCount > 0)
        'Attachments include $imageCount image(s) and $documentCount document(s), helping keep a complete digital file.',
      if (attachmentsCount < records.length)
        'Some records still have no supporting file attached yet, so there is room to strengthen your digital archive.',
    ];

    var momentumLabel = 'Building';
    if (trendPoints.length >= 2) {
      final first = trendPoints.first.value;
      final last = trendPoints.last.value;
      if (last > first) {
        insights.add('Numeric test values are trending upward across the selected period.');
        momentumLabel = 'Upward';
      } else if (last < first) {
        insights.add('Numeric test values are trending downward across the selected period.');
        momentumLabel = 'Improving';
      } else {
        insights.add('Numeric test values are stable across the selected period.');
        momentumLabel = 'Stable';
      }
    } else {
      insights.add('Add more numeric lab records to unlock stronger trend comparisons.');
    }

    final doctorNames = records.map((e) => e.doctor.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
    final facilities = records.map((e) => e.facility.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
    final highlights = <String>[
      '$attachmentsCount attachments archived',
      '${DateFormat('dd MMM').format(earliestRecord.recordedAt)} to ${DateFormat('dd MMM').format(latestRecord.recordedAt)} activity',
      if (doctorNames.isNotEmpty) 'Most recent doctor: ${latestRecord.doctor.isNotEmpty ? latestRecord.doctor : doctorNames.first}',
      if (facilities.isNotEmpty) 'Facilities covered: ${facilities.length}',
      if (busiestCategory != null) 'Top category: ${busiestCategory.key.label}',
    ];

    final narrative = StringBuffer()
      ..write(
        'Between ${DateFormat('dd MMM').format(periodStart)} and ${DateFormat('dd MMM yyyy').format(now)}, '
        'you captured ${records.length} record(s) across ${categoryCounts.length} category folders. ',
      )
      ..write(
        'Your archive quality is $coverageScore, with $attachmentsCount attached file(s) and $distinctDoctors doctor reference(s). ',
      );
    if (busiestCategory != null) {
      narrative.write('${busiestCategory.key.label} leads this period, which suggests that area needed the most attention. ');
    }
    if (trendPoints.length >= 2) {
      final direction = momentumLabel == 'Improving'
          ? 'improving'
          : momentumLabel == 'Upward'
              ? 'moving upward'
              : 'holding steady';
      narrative.write('Your numeric readings are $direction in the selected window. ');
    } else {
      narrative.write('Numeric trend coverage is still light, so the next few lab values will make the report more precise. ');
    }
    if (latestRecord.notes.trim().isNotEmpty) {
      narrative.write('Latest note highlight: ${_clipText(latestRecord.notes, 120)}');
    }

    final minValue =
        trendPoints.isEmpty ? 0.0 : trendPoints.map((e) => e.value).reduce((a, b) => a < b ? a : b) - 5;
    final maxValue =
        trendPoints.isEmpty ? 100.0 : trendPoints.map((e) => e.value).reduce((a, b) => a > b ? a : b) + 5;

    return _ReportSummary(
      header: 'This report now reads your timeline, record completeness, uploads, and measurable values together.',
      insights: insights,
      trendPoints: trendPoints,
      recordsCount: records.length,
      distinctDoctors: distinctDoctors,
      labCount: labCount,
      imageCount: imageCount,
      documentCount: documentCount,
      minValue: minValue,
      maxValue: maxValue,
      periodLabel: '${DateFormat('dd MMM').format(periodStart)} - ${DateFormat('dd MMM yyyy').format(now)}',
      coverageScore: coverageScore,
      momentumLabel: momentumLabel,
      narrative: narrative.toString(),
      highlights: highlights,
      categoryBreakdown: categoryCounts,
    );
  }

  String _clipText(String input, int maxLength) {
    final flat = input.replaceAll('\n', ' ').trim();
    if (flat.length <= maxLength) return flat;
    return '${flat.substring(0, maxLength - 3)}...';
  }

  Future<String> _storeAttachmentFile({
    required String sourcePath,
    required String originalName,
    Uint8List? bytes,
  }) async {
    try {
      if (sourcePath.isEmpty) {
        if (bytes == null || bytes.isEmpty) return '';
        final rootDir = await getApplicationDocumentsDirectory();
        final attachmentsDir = Directory(
          '${rootDir.path}${Platform.pathSeparator}health_records_attachments',
        );
        if (!await attachmentsDir.exists()) {
          await attachmentsDir.create(recursive: true);
        }

        final extensionMatch = RegExp(r'(\.[A-Za-z0-9]+)$').firstMatch(originalName);
        final extension = extensionMatch?.group(1) ?? '';
        final safeBase = originalName
            .replaceAll(RegExp(r'(\.[A-Za-z0-9]+)$'), '')
            .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
            .replaceAll(RegExp(r'_+'), '_')
            .trim();
        final fileName =
            '${safeBase.isEmpty ? 'attachment' : safeBase}_${DateTime.now().microsecondsSinceEpoch}$extension';
        final targetPath = '${attachmentsDir.path}${Platform.pathSeparator}$fileName';
        await File(targetPath).writeAsBytes(bytes, flush: true);
        return targetPath;
      }

      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) return sourcePath;

      final rootDir = await getApplicationDocumentsDirectory();
      final attachmentsDir = Directory(
        '${rootDir.path}${Platform.pathSeparator}health_records_attachments',
      );
      if (!await attachmentsDir.exists()) {
        await attachmentsDir.create(recursive: true);
      }

      final extensionMatch = RegExp(r'(\.[A-Za-z0-9]+)$').firstMatch(originalName);
      final extension = extensionMatch?.group(1) ?? '';
      final safeBase = originalName
          .replaceAll(RegExp(r'(\.[A-Za-z0-9]+)$'), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
          .replaceAll(RegExp(r'_+'), '_')
          .trim();
      final fileName =
          '${safeBase.isEmpty ? 'attachment' : safeBase}_${DateTime.now().microsecondsSinceEpoch}$extension';
      final targetPath = '${attachmentsDir.path}${Platform.pathSeparator}$fileName';
      await sourceFile.copy(targetPath);
      return targetPath;
    } catch (_) {
      return sourcePath;
    }
  }

  bool _isImagePath(String value) {
    final lower = value.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp');
  }

  _CategoryFormConfig _formConfigFor(HealthRecordCategory category) {
    switch (category) {
      case HealthRecordCategory.labReports:
        return const _CategoryFormConfig(
          titleLabel: 'Lab Report Title',
          doctorLabel: 'Ordering Doctor',
          facilityLabel: 'Lab or Hospital',
          testTypeLabel: 'Test Type',
          notesLabel: 'Observations or Notes',
          showDoctor: true,
          showFacility: true,
          showTestType: true,
          showNumericValue: true,
        );
      case HealthRecordCategory.surgeries:
        return const _CategoryFormConfig(
          titleLabel: 'Surgery or Procedure Name',
          doctorLabel: 'Surgeon',
          facilityLabel: 'Hospital',
          notesLabel: 'Procedure Summary and Recovery Notes',
          showDoctor: true,
          showFacility: true,
        );
      case HealthRecordCategory.prescriptions:
        return const _CategoryFormConfig(
          titleLabel: 'Prescription Title',
          doctorLabel: 'Prescribing Doctor',
          facilityLabel: 'Clinic or Hospital',
          notesLabel: 'Prescription Details',
          showDoctor: true,
          showFacility: true,
        );
      case HealthRecordCategory.medicineList:
        return const _CategoryFormConfig(
          titleLabel: 'Medicine List Title',
          doctorLabel: 'Managing Doctor',
          notesLabel: 'Medicine Names, Dosage, and Schedule',
          showDoctor: true,
        );
      case HealthRecordCategory.certificates:
        return const _CategoryFormConfig(
          titleLabel: 'Certificate Title',
          doctorLabel: 'Doctor or Issuer',
          facilityLabel: 'Hospital or Organization',
          notesLabel: 'Certificate Notes',
          showDoctor: true,
          showFacility: true,
        );
      case HealthRecordCategory.consultations:
        return const _CategoryFormConfig(
          titleLabel: 'Consultation Title',
          doctorLabel: 'Consulting Doctor',
          facilityLabel: 'Clinic or Hospital',
          testTypeLabel: 'Specialty or Visit Type',
          notesLabel: 'Consultation Notes',
          showDoctor: true,
          showFacility: true,
          showTestType: true,
        );
      case HealthRecordCategory.imaging:
        return const _CategoryFormConfig(
          titleLabel: 'Imaging Report Title',
          doctorLabel: 'Referring Doctor',
          facilityLabel: 'Imaging Center',
          testTypeLabel: 'Imaging Type',
          notesLabel: 'Findings and Notes',
          showDoctor: true,
          showFacility: true,
          showTestType: true,
        );
      case HealthRecordCategory.other:
      default:
        return const _CategoryFormConfig(
          titleLabel: 'Record Title',
          doctorLabel: 'Doctor or Contact',
          facilityLabel: 'Facility',
          notesLabel: 'Notes',
          showDoctor: true,
          showFacility: true,
        );
    }
  }
}

class _RecordTile extends ConsumerWidget {
  const _RecordTile({required this.record});

  final HealthDocumentRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(healthDocumentsProvider).query;
    final match = findSearchMatch(record, query);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetails(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.sage200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(record.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(
                    DateFormat('dd MMM yyyy').format(record.recordedAt),
                    style: const TextStyle(color: AppColors.sage600, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  _miniLabel(record.category.label),
                  if (record.customFolder.isNotEmpty) _miniLabel(record.customFolder),
                  if (record.doctor.isNotEmpty) _miniLabel(record.doctor),
                  if (record.testType.isNotEmpty) _miniLabel(record.testType),
                  if (record.numericValue != null) _miniLabel('${record.numericValue} ${record.numericUnit}'.trim()),
                ],
              ),
              if (record.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(record.notes, style: const TextStyle(color: AppColors.sage700)),
              ],
              if (match != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7FBF8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.sage200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        match.isOcr ? 'OCR match' : '${match.label} match',
                        style: const TextStyle(color: AppColors.sage700, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      _HighlightedSnippet(text: match.text, query: query),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _openEdit(context),
                    child: const Text('Edit'),
                  ),
                  TextButton(
                    onPressed: () => ref.read(healthDocumentsProvider.notifier).removeRecord(record.id),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniLabel(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sage100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.sage700, fontSize: 12)),
    );
  }

  void _openDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.84,
            maxChildSize: 0.95,
            minChildSize: 0.55,
            builder: (context, scrollController) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.sage200,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(record.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _miniLabel(record.category.label),
                        if (record.customFolder.isNotEmpty) _miniLabel(record.customFolder),
                        if (record.doctor.isNotEmpty) _miniLabel(record.doctor),
                        if (record.testType.isNotEmpty) _miniLabel(record.testType),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        children: [
                          _detailRow('Date', DateFormat('dd MMM yyyy, hh:mm a').format(record.recordedAt)),
                          if (record.facility.isNotEmpty) _detailRow('Facility', record.facility),
                          if (record.numericValue != null)
                            _detailRow('Value', '${record.numericValue} ${record.numericUnit}'.trim()),
                          if (record.notes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text('Notes', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(record.notes, style: const TextStyle(color: AppColors.sage700, height: 1.4)),
                          ],
                          const SizedBox(height: 14),
                          const Text('Attached Files', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          if (record.attachments.isEmpty)
                            const Text('No attachments.')
                          else
                            for (final att in record.attachments) ...[
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7FBF8),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.sage200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(att.fileName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    Text(
                                      _isVisualAttachment(att) ? 'Image attachment' : 'Document attachment',
                                      style: const TextStyle(fontSize: 12, color: AppColors.sage600),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildAttachmentPreview(att),
                                    if (!kIsWeb) ...[
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: () => _openAttachmentPreview(context, att),
                                        icon: const Icon(Icons.open_in_new_outlined),
                                        label: Text(_isVisualAttachment(att) ? 'Open image' : 'Open document'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(child: Text(value, style: const TextStyle(color: AppColors.sage700))),
        ],
      ),
    );
  }

  Widget _attachmentInfoBanner(String text, {bool warning = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warning ? const Color(0xFFFFF6EB) : const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: warning ? const Color(0xFFF1D3A8) : AppColors.sage200),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.sage700)),
    );
  }

  Widget _buildAttachmentPreview(HealthAttachment attachment) {
    if (kIsWeb) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<Uint8List?>(
      future: _loadPreviewBytes(attachment),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: double.infinity,
            height: 220,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF7FBF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.sage200),
            ),
            child: const CircularProgressIndicator(),
          );
        }

        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return GestureDetector(
            onTap: () => _openAttachmentPreview(context, attachment, bytes: bytes),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                bytes,
                width: double.infinity,
                height: 260,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) {
                  return _attachmentInfoBanner(
                    'This file is attached, but it could not be rendered as an image preview.',
                  );
                },
              ),
            ),
          );
        }

        if (_isVisualAttachment(attachment)) {
          return GestureDetector(
            onTap: () => _openAttachmentPreview(context, attachment),
            child: _attachmentInfoBanner(
              'This image file is attached, but preview could not be loaded from storage.',
              warning: true,
            ),
          );
        }

        return GestureDetector(
          onTap: () => _openAttachmentPreview(context, attachment),
          child: _attachmentInfoBanner(
            'This file is attached. Tap to open it.',
          ),
        );
      },
    );
  }

  Future<Uint8List?> _loadPreviewBytes(HealthAttachment attachment) async {
    try {
      if (attachment.inlineDataBase64.trim().isNotEmpty) {
        return base64Decode(attachment.inlineDataBase64);
      }
      final file = File(attachment.path);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  void _openEdit(BuildContext context) {
    final state = context.findAncestorStateOfType<_HealthRecordsScreenState>();
    state?._showRecordSheet(context, existing: record);
  }

  Future<void> _openAttachmentPreview(
    BuildContext context,
    HealthAttachment attachment, {
    Uint8List? bytes,
  }) async {
    if (!_isVisualAttachment(attachment)) {
      await _openAttachment(attachment);
      return;
    }

    final previewBytes = bytes ?? await _loadPreviewBytes(attachment);
    if (!context.mounted || previewBytes == null || previewBytes.isEmpty) {
      await _openAttachment(attachment);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                attachment.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.memory(
                  previewBytes,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAttachment(HealthAttachment attachment) async {
    final uri = Uri.file(attachment.path);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  bool _isVisualAttachment(HealthAttachment attachment) {
    return attachment.type == HealthAttachmentType.image ||
        attachment.fileName.toLowerCase().endsWith('.jpg') ||
        attachment.fileName.toLowerCase().endsWith('.jpeg') ||
        attachment.fileName.toLowerCase().endsWith('.png') ||
        attachment.fileName.toLowerCase().endsWith('.webp') ||
        attachment.fileName.toLowerCase().endsWith('.gif') ||
        attachment.fileName.toLowerCase().endsWith('.bmp') ||
        attachment.path.toLowerCase().endsWith('.jpg') ||
        attachment.path.toLowerCase().endsWith('.jpeg') ||
        attachment.path.toLowerCase().endsWith('.png') ||
        attachment.path.toLowerCase().endsWith('.webp') ||
        attachment.path.toLowerCase().endsWith('.gif') ||
        attachment.path.toLowerCase().endsWith('.bmp');
  }
}

class _HighlightedSnippet extends StatelessWidget {
  const _HighlightedSnippet({
    required this.text,
    required this.query,
  });

  final String text;
  final String query;

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return Text(_trimText(text), style: const TextStyle(color: AppColors.sage700, fontSize: 12));
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = normalizedQuery.toLowerCase();
    final matchIndex = lowerText.indexOf(lowerQuery);
    final snippet = _buildSnippet(text, matchIndex, normalizedQuery.length);
    final snippetLower = snippet.toLowerCase();
    final localIndex = snippetLower.indexOf(lowerQuery);

    if (localIndex == -1) {
      return Text(snippet, style: const TextStyle(color: AppColors.sage700, fontSize: 12));
    }

    final before = snippet.substring(0, localIndex);
    final matched = snippet.substring(localIndex, localIndex + normalizedQuery.length);
    final after = snippet.substring(localIndex + normalizedQuery.length);

    return RichText(
      text: TextSpan(
        style: const TextStyle(color: AppColors.sage700, fontSize: 12),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: matched,
            style: const TextStyle(
              backgroundColor: Color(0xFFFFF0A8),
              color: AppColors.sage900,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }

  String _buildSnippet(String source, int matchIndex, int queryLength) {
    if (matchIndex < 0) return _trimText(source);
    final start = (matchIndex - 40).clamp(0, source.length);
    final end = (matchIndex + queryLength + 60).clamp(0, source.length);
    var snippet = source.substring(start, end).replaceAll('\n', ' ');
    if (start > 0) snippet = '...$snippet';
    if (end < source.length) snippet = '$snippet...';
    return snippet;
  }

  String _trimText(String source) {
    final flat = source.replaceAll('\n', ' ');
    if (flat.length <= 120) return flat;
    return '${flat.substring(0, 117)}...';
  }
}

class _CategoryFormConfig {
  const _CategoryFormConfig({
    required this.titleLabel,
    required this.notesLabel,
    this.doctorLabel = 'Doctor',
    this.facilityLabel = 'Facility',
    this.testTypeLabel = 'Type',
    this.showDoctor = false,
    this.showFacility = false,
    this.showTestType = false,
    this.showNumericValue = false,
  });

  final String titleLabel;
  final String notesLabel;
  final String doctorLabel;
  final String facilityLabel;
  final String testTypeLabel;
  final bool showDoctor;
  final bool showFacility;
  final bool showTestType;
  final bool showNumericValue;
}

class _NumericEntryDraft {
  _NumericEntryDraft({
    String label = '',
    String value = '',
    String unit = '',
    String referenceRange = '',
  })  : labelController = TextEditingController(text: label),
        valueController = TextEditingController(text: value),
        unitController = TextEditingController(text: unit),
        rangeController = TextEditingController(text: referenceRange);

  final TextEditingController labelController;
  final TextEditingController valueController;
  final TextEditingController unitController;
  final TextEditingController rangeController;

  HealthNumericEntry? toEntry() {
    final parsed = double.tryParse(valueController.text.trim());
    final label = labelController.text.trim();
    final unit = unitController.text.trim();
    final range = rangeController.text.trim();
    if (parsed == null && label.isEmpty && unit.isEmpty && range.isEmpty) {
      return null;
    }
    return HealthNumericEntry(
      label: label,
      value: parsed,
      unit: unit,
      referenceRange: range,
    );
  }

  void dispose() {
    labelController.dispose();
    valueController.dispose();
    unitController.dispose();
    rangeController.dispose();
  }
}

class _ReportSummary {
  const _ReportSummary({
    required this.header,
    required this.periodLabel,
    required this.coverageScore,
    required this.momentumLabel,
    required this.narrative,
    required this.highlights,
    required this.categoryBreakdown,
    required this.insights,
    required this.trendPoints,
    required this.recordsCount,
    required this.distinctDoctors,
    required this.labCount,
    required this.imageCount,
    required this.documentCount,
    required this.minValue,
    required this.maxValue,
  });

  const _ReportSummary.empty({
    required this.periodLabel,
  })
      : header = 'No records available for this report range yet.',
        coverageScore = 'Starting',
        momentumLabel = 'Waiting',
        narrative = 'Add records in this window to unlock a timeline summary, category mix, and trend story.',
        highlights = const <String>['No activity captured yet'],
        categoryBreakdown = const <HealthRecordCategory, int>{},
        insights = const <String>['Add records in this time window to generate a weekly or monthly report.'],
        trendPoints = const <HealthTrendPoint>[],
        recordsCount = 0,
        distinctDoctors = 0,
        labCount = 0,
        imageCount = 0,
        documentCount = 0,
        minValue = 0,
        maxValue = 100;

  final String header;
  final String periodLabel;
  final String coverageScore;
  final String momentumLabel;
  final String narrative;
  final List<String> highlights;
  final Map<HealthRecordCategory, int> categoryBreakdown;
  final List<String> insights;
  final List<HealthTrendPoint> trendPoints;
  final int recordsCount;
  final int distinctDoctors;
  final int labCount;
  final int imageCount;
  final int documentCount;
  final double minValue;
  final double maxValue;
}
