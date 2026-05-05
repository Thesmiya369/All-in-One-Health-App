import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../data/ai_analysis_controller.dart';
import '../data/ai_analysis_service.dart';

class AiAnalysisScreen extends ConsumerStatefulWidget {
  const AiAnalysisScreen({super.key});

  @override
  ConsumerState<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends ConsumerState<AiAnalysisScreen> {
  final _chatController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aiAnalysisProvider.notifier).runAnalysis();
    });
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiAnalysisProvider);
    final controller = ref.read(aiAnalysisProvider.notifier);
    final result = state.result;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'AI Analysis',
            subtitle: 'Hybrid health insights using rule-based checks and OpenAI-backed analysis.',
          ),
          const SizedBox(height: 16),
          GlassCard(
            color: const Color(0xFFF7FBF8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    state.backendUsed
                        ? 'Hybrid analysis mode is active with backend AI support.'
                        : 'Rule-based fallback is active. Add MEDICAL_REPORT_AI_BASE_URL to enable OpenAI-backed analysis.',
                    style: const TextStyle(color: AppColors.sage700),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: state.isAnalyzing ? null : controller.runAnalysis,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(state.isAnalyzing ? 'Analyzing...' : 'Run Analysis'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (state.error != null) ...[
            GlassCard(child: Text(state.error!, style: const TextStyle(color: AppColors.danger))),
            const SizedBox(height: 16),
          ],
          if (state.isAnalyzing && result == null)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else if (result != null) ...[
            _scoreCard(result),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(width: 420, child: _statusCard(result)),
                SizedBox(width: 420, child: _riskCard(result)),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(width: 420, child: _suggestionsCard(result)),
                SizedBox(width: 420, child: _doctorCard(result)),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(width: 420, child: _trendsCard(result)),
                SizedBox(width: 420, child: _weeklyPlanCard(result.weeklyPlan)),
              ],
            ),
            const SizedBox(height: 16),
            _chatCard(state),
            const SizedBox(height: 16),
            GlassCard(
              child: Text(
                result.disclaimer,
                style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _scoreCard(AiAnalysisResult result) {
    final score = result.healthScore.clamp(0, 100);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE9F8EE), Color(0xFFF8FBFA), Color(0xFFEAF1FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Health Score', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: CircularProgressIndicator(
                      value: score / 100,
                      strokeWidth: 9,
                      backgroundColor: AppColors.sage100,
                      color: _scoreColor(score),
                    ),
                  ),
                  Text('$score', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(result.summary, style: const TextStyle(color: AppColors.sage700, height: 1.4)),
                    const SizedBox(height: 10),
                    Text(
                      score >= 80 ? 'Overall wellness is on a strong track.' : score >= 60 ? 'There are a few areas to improve.' : 'Several wellness signals need attention.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusCard(AiAnalysisResult result) {
    return _listCard('Current Health Status', result.currentStatus, Icons.monitor_heart_outlined);
  }

  Widget _suggestionsCard(AiAnalysisResult result) {
    return _listCard('Lifestyle Suggestions', result.lifestyleSuggestions, Icons.tips_and_updates_outlined);
  }

  Widget _doctorCard(AiAnalysisResult result) {
    return _listCard('Doctor Suggestions', result.doctorSuggestions, Icons.local_hospital_outlined);
  }

  Widget _trendsCard(AiAnalysisResult result) {
    return _listCard('Trend Insights', result.trendInsights, Icons.trending_up_outlined);
  }

  Widget _riskCard(AiAnalysisResult result) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Risk Meter', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (final risk in result.riskPrediction) ...[
            _riskRow(risk),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _weeklyPlanCard(AiWeeklyPlan plan) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Personalized Weekly Plan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _planSection('Diet', plan.diet),
          const SizedBox(height: 10),
          _planSection('Exercise', plan.exercise),
          const SizedBox(height: 10),
          _planSection('Sleep', plan.sleep),
        ],
      ),
    );
  }

  Widget _chatCard(AiAnalysisState state) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI Chat Assistant', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _chatController,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Ask a health question based on your data',
              suffixIcon: IconButton(
                onPressed: state.isChatLoading
                    ? null
                    : () async {
                        final message = _chatController.text.trim();
                        if (message.isEmpty) return;
                        _chatController.clear();
                        await ref.read(aiAnalysisProvider.notifier).askQuestion(message);
                      },
                icon: const Icon(Icons.send_outlined),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (state.chatMessages.isEmpty)
            const Text('Ask things like: "Why is my hemoglobin low?" or "How can I improve sleep this week?"')
          else
            for (final message in state.chatMessages.reversed.take(4)) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FBF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.sage200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message.question, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(message.answer, style: const TextStyle(color: AppColors.sage700, height: 1.4)),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _listCard(String title, List<String> items, IconData icon) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.sage600),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 12),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome_outlined, size: 18, color: AppColors.sage600),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item, style: const TextStyle(color: AppColors.sage700))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _riskRow(AiRiskItem risk) {
    final levelValue = switch (risk.level.toLowerCase()) {
      'high' => 0.9,
      'medium' => 0.55,
      _ => 0.25,
    };
    final color = switch (risk.level.toLowerCase()) {
      'high' => AppColors.danger,
      'medium' => AppColors.warning,
      _ => AppColors.sage500,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(risk.name, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(risk.level, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: levelValue,
            minHeight: 10,
            backgroundColor: AppColors.sage100,
            color: color,
          ),
        ),
        const SizedBox(height: 8),
        Text(risk.reason, style: const TextStyle(color: AppColors.sage700)),
      ],
    );
  }

  Widget _planSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(item, style: const TextStyle(color: AppColors.sage700)),
          ),
      ],
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.sage500;
    if (score >= 60) return AppColors.warning;
    return AppColors.danger;
  }
}
