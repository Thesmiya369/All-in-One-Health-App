import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_documents_service.dart';
import '../../ai_analysis/data/ai_analysis_controller.dart';
import '../../dashboard/data/health_repository.dart';
import '../../dashboard/domain/health_metrics.dart';
import '../../profile/data/profile_controller.dart';
import '../data/lifestyle_controller.dart';

enum _LifestyleTab { dashboard, habits, diet, exercise, periods }

class LifestyleScreen extends ConsumerStatefulWidget {
  const LifestyleScreen({super.key});

  @override
  ConsumerState<LifestyleScreen> createState() => _LifestyleScreenState();
}

class _LifestyleScreenState extends ConsumerState<LifestyleScreen> {
  _LifestyleTab _tab = _LifestyleTab.dashboard;
  final _assistantController = TextEditingController();
  String _habitTrendRange = 'weekly';
  String _calorieTrendRange = 'weekly';
  DateTime _calorieSelectedDate = DateTime.now();

  @override
  void dispose() {
    _assistantController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lifestyleProvider);
    final aiState = ref.watch(aiAnalysisProvider);
    final controller = ref.read(lifestyleProvider.notifier);
    final profile = ref.watch(profileProvider).profile;
    final metrics = ref.watch(healthMetricsStreamProvider).valueOrNull;
    final dietPlan = controller.buildDietPlan();
    final recommendations = controller.buildRecommendations();
    final recordAnalysis = ref.read(healthDocumentsProvider.notifier).buildAnalysis();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Lifestyle & Fitness',
            subtitle: 'Habits, diet, exercise, rewards, and adaptive wellness planning.',
          ),
          const SizedBox(height: 16),
          if (state.error != null) ...[
            GlassCard(
              child: Text(state.error!, style: const TextStyle(color: AppColors.danger)),
            ),
            const SizedBox(height: 16),
          ],
          _topSummary(controller, state, dietPlan, metrics),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _tabChip(_LifestyleTab.dashboard, 'Dashboard'),
              _tabChip(_LifestyleTab.habits, 'Habits'),
              _tabChip(_LifestyleTab.diet, 'Diet'),
              _tabChip(_LifestyleTab.exercise, 'Exercise'),
              _tabChip(_LifestyleTab.periods, 'Periods'),
            ],
          ),
          const SizedBox(height: 16),
          if (state.isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else ...[
            if (_tab == _LifestyleTab.dashboard)
              _dashboardTab(controller, state, profile, recommendations, recordAnalysis, metrics),
            if (_tab == _LifestyleTab.habits) _habitsTab(controller, state),
            if (_tab == _LifestyleTab.diet) _dietTab(controller, state, dietPlan),
            if (_tab == _LifestyleTab.exercise) _exerciseTab(controller, state),
            if (_tab == _LifestyleTab.periods) _periodsTab(controller, state),
          ],
          const SizedBox(height: 16),
          _assistantCard(aiState),
        ],
      ),
    );
  }

  Widget _topSummary(
    LifestyleController controller,
    LifestyleState state,
    List<DietMeal> dietPlan,
    HealthMetrics? metrics,
  ) {
    final targetCalories = controller.targetCaloriesForProfile();
    final loggedCalories = controller.caloriesLoggedToday();
    final bestStreak = state.habits.isEmpty
        ? 0
        : state.habits.map((habit) => habit.currentStreak()).reduce((a, b) => a > b ? a : b);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE5F5EC), Color(0xFFF8FBFA), Color(0xFFE9F0FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.sage200),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricCard('Habit Progress', '${(controller.habitCompletionRatioToday() * 100).round()}%', width: tileWidth),
              _metricCard('Calories', '$loggedCalories / $targetCalories', width: tileWidth),
              _metricCard('Exercise', '${(controller.exerciseCompletionRatioToday() * 100).round()}%', width: tileWidth),
              _metricCard('Meals Planned', dietPlan.length.toString(), width: tileWidth),
              _metricCard('Best Streak', '$bestStreak day${bestStreak == 1 ? '' : 's'}', width: tileWidth),
              _metricCard('Steps', metrics?.steps.toString() ?? '0', width: tileWidth),
            ],
          );
        },
      ),
    );
  }

  Widget _dashboardTab(
    LifestyleController controller,
    LifestyleState state,
    HealthProfileData profile,
    List<String> recommendations,
    HealthAnalysisSummary recordAnalysis,
    HealthMetrics? metrics,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(width: 420, child: _wellnessProgressCard(controller)),
            SizedBox(
              width: 420,
              child: _recommendationCard(recommendations, recordAnalysis, profile, metrics),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(width: 420, child: _rewardCard(controller, state)),
            SizedBox(width: 420, child: _smartNotificationCard(controller, state, metrics)),
          ],
        ),
        const SizedBox(height: 16),
        _recentActivityCard(state, metrics),
      ],
    );
  }

  Widget _habitsTab(LifestyleController controller, LifestyleState state) {
    final habitTrend = controller.weeklyHabitProgress();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 420,
                child: Text(
                  'Track custom habits with a daily checklist, streaks, progress, and reminder notifications.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openHabitDialog(controller),
                icon: const Icon(Icons.add),
                label: const Text('Add Habit'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Habit Progress Graph',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Weekly'),
                    selected: _habitTrendRange == 'weekly',
                    onSelected: (_) => setState(() => _habitTrendRange = 'weekly'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Monthly'),
                    selected: _habitTrendRange == 'monthly',
                    onSelected: (_) => setState(() => _habitTrendRange = 'monthly'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: _simpleTrendChart(
                  values: _habitTrendRange == 'weekly'
                      ? habitTrend
                      : List<double>.generate(4, (index) {
                          final start = index * 2;
                          final slice = habitTrend.skip(start).take(2).toList();
                          if (slice.isEmpty) return 0;
                          return slice.reduce((a, b) => a + b) / slice.length;
                        }),
                  labels: _habitTrendRange == 'weekly'
                      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      : const ['W1', 'W2', 'W3', 'W4'],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (state.habits.isEmpty)
          const GlassCard(child: Text('No habits yet. Add one to start a daily streak.'))
        else
          for (final habit in state.habits) ...[
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: habit.isCompletedOn(_uiDayKey(DateTime.now())),
                        onChanged: (_) => controller.toggleHabit(habit.id),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(habit.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (habit.reminderHour != null && habit.reminderMinute != null)
                              Text(
                                'Reminder: ${_timeLabel(habit.reminderHour!, habit.reminderMinute!)}',
                                style: const TextStyle(color: AppColors.sage700),
                              ),
                          ],
                        ),
                      ),
                      _badge('Streak ${habit.currentStreak()}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    habit.isCompletedOn(_uiDayKey(DateTime.now()))
                        ? 'Checked off for today'
                        : 'Pending in today\'s checklist',
                    style: const TextStyle(color: AppColors.sage700),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: habit.currentStreak() == 0 ? 0.08 : (habit.currentStreak() / 14).clamp(0, 1),
                      backgroundColor: AppColors.sage100,
                      color: AppColors.sage500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Reminder style: notification alert${habit.reminderHour != null ? ' with an exact alarm-style trigger' : ''}.',
                    style: const TextStyle(color: AppColors.sage600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _dietTab(LifestyleController controller, LifestyleState state, List<DietMeal> dietPlan) {
    final loggedToday = controller.caloriesLoggedForDate(_calorieSelectedDate);
    final targetCalories = controller.targetCaloriesForProfile();
    final chartValues = controller.calorieSeries(_calorieTrendRange, _calorieSelectedDate);
    final chartLabels = _calorieTrendRange == 'weekly'
        ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : const ['W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'W7', 'W8'];
    final dayLogs = state.foodLogs.where((item) => _uiDayKey(item.loggedAt) == _uiDayKey(_calorieSelectedDate)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Personalized Diet Plan',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(
                'Generated from profile goals, conditions, and lifestyle context with a daily calorie target of $targetCalories kcal.',
                style: const TextStyle(color: AppColors.sage700),
              ),
              const SizedBox(height: 14),
              for (final meal in dietPlan) ...[
                _mealTile(meal),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 420,
                child: Text(
                  'Log food by item and portion size. Calories are estimated automatically from the selected portion unit.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openFoodLogDialog(controller),
                icon: const Icon(Icons.add),
                label: const Text('Log Food'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Calorie Tracking',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Text(
                '${DateFormat('dd MMM yyyy').format(_calorieSelectedDate)}: $loggedToday / $targetCalories kcal',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: (loggedToday / targetCalories).clamp(0, 1),
                  backgroundColor: AppColors.sage100,
                  color: AppColors.sage500,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Weekly'),
                    selected: _calorieTrendRange == 'weekly',
                    onSelected: (_) => setState(() => _calorieTrendRange = 'weekly'),
                  ),
                  ChoiceChip(
                    label: const Text('Monthly'),
                    selected: _calorieTrendRange == 'monthly',
                    onSelected: (_) => setState(() => _calorieTrendRange = 'monthly'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _calorieSelectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _calorieSelectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(DateFormat('dd MMM yyyy').format(_calorieSelectedDate)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(height: 220, child: _simpleTrendChart(values: chartValues, labels: chartLabels)),
              const SizedBox(height: 14),
              if (dayLogs.isEmpty)
                const Text('No foods logged for the selected date.')
              else
                for (final log in dayLogs.take(8))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${log.mealType}: ${log.name} - ${log.portionAmount % 1 == 0 ? log.portionAmount.toInt() : log.portionAmount} ${log.portionUnit} - ${log.calories} kcal',
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _exerciseTab(LifestyleController controller, LifestyleState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Personalized workout plans based on fitness level, health conditions, and goals with beginner-friendly home workouts.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: state.fitnessLevel,
                items: const ['Beginner', 'Intermediate', 'Advanced']
                    .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) controller.setFitnessLevel(value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final item in state.exercises) ...[
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text('${item.focusArea} | ${item.durationMinutes} min', style: const TextStyle(color: AppColors.sage700)),
                        ],
                      ),
                    ),
                    _badge(item.beginnerFriendly ? 'Home Friendly' : 'Workout'),
                  ],
                ),
                const SizedBox(height: 10),
                Text(item.description, style: const TextStyle(color: AppColors.sage700)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Checkbox(
                      value: item.isCompletedOn(_uiDayKey(DateTime.now())),
                      onChanged: (_) => controller.toggleExercise(item.id),
                    ),
                    const Text('Mark completed today'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _periodsTab(LifestyleController controller, LifestyleState state) {
    final nextDate = controller.nextExpectedPeriodDate();
    final cycleLengths = controller.cycleLengthsChart();
    final averageCycle = controller.averageCycleLength();
    final averageLength = controller.averagePeriodLength();
    final recentEntries = [...state.periodLogs]..sort((a, b) => b.date.compareTo(a.date));
    final cycles = controller.periodCycleSummaries();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF3F6), Color(0xFFFFFBFD), Color(0xFFF7F0FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF2CBD8)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricCard('Next expected', nextDate == null ? 'Add logs' : DateFormat('dd MMM').format(nextDate)),
              _metricCard('Avg cycle', '$averageCycle days'),
              _metricCard('Avg period', '$averageLength days'),
              _metricCard('Entries', state.periodLogs.length.toString()),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: Text(
                      'Period Log',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openPeriodRangeDialog(controller),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Period'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Enter your period start date and end date manually, then save flow, cramps, mood, and notes.',
                style: const TextStyle(color: AppColors.sage700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _markerChip('Flow', const Color(0xFFD857A3)),
                  _markerChip('Mood', const Color(0xFF7D86F7)),
                  _markerChip('Cramps', const Color(0xFFF1A23C)),
                ],
              ),
              const SizedBox(height: 16),
              if (cycles.isEmpty)
                const Text('No periods logged yet.')
              else
                for (final cycle in cycles) ...[
                  _periodCycleTile(cycle),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(width: 420, child: _cycleChartCard(cycleLengths, averageCycle)),
            SizedBox(width: 420, child: _periodInsightCard(controller, recentEntries, nextDate)),
          ],
        ),
      ],
    );
  }

  Widget _assistantCard(AiAnalysisState aiState) {
    final latestMessage = aiState.chatMessages.isEmpty ? null : aiState.chatMessages.last;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lifestyle Assistant',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            'Ask for meals, routines, exercise, or habit advice using your profile, records, and tracked data.',
            style: const TextStyle(color: AppColors.sage700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _assistantController,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Example: Suggest me a meal tonight after analyzing all my records',
              suffixIcon: IconButton(
                onPressed: aiState.isChatLoading
                    ? null
                    : () async {
                        final message = _assistantController.text.trim();
                        if (message.isEmpty) return;
                        _assistantController.clear();
                        await ref.read(aiAnalysisProvider.notifier).askQuestion(message);
                      },
                icon: aiState.isChatLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const Icon(Icons.send_outlined),
              ),
            ),
            onSubmitted: aiState.isChatLoading
                ? null
                : (_) async {
                    final message = _assistantController.text.trim();
                    if (message.isEmpty) return;
                    _assistantController.clear();
                    await ref.read(aiAnalysisProvider.notifier).askQuestion(message);
                  },
          ),
          if (aiState.error != null) ...[
            const SizedBox(height: 12),
            Text(aiState.error!, style: const TextStyle(color: AppColors.danger)),
          ],
          if (latestMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FBF8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.sage200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your prompt',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.sage600,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(latestMessage.question),
                  const SizedBox(height: 12),
                  Text(
                    'Assistant response',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.sage600,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    latestMessage.answer,
                    style: const TextStyle(color: AppColors.sage700, height: 1.45),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Text(
              'No assistant response yet. Ask for a meal, routine, or workout suggestion.',
              style: const TextStyle(color: AppColors.sage600),
            ),
          ],
          if (!aiState.backendUsed) ...[
            const SizedBox(height: 10),
            Text(
              'AI backend is not connected, so responses may fall back to limited local guidance.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _markerChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    );
  }

  Widget _periodCycleTile(PeriodCycleSummary cycle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF2CBD8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${DateFormat('dd MMM yyyy').format(cycle.startDate)} - ${DateFormat('dd MMM yyyy').format(cycle.endDate)}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.sage800),
          ),
          const SizedBox(height: 6),
          Text('${cycle.days} day${cycle.days == 1 ? '' : 's'} logged', style: const TextStyle(color: AppColors.sage700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _markerChip('Flow: ${cycle.flow}', _flowColor(cycle.flow)),
              _markerChip('Mood: ${cycle.mood}', const Color(0xFF7D86F7)),
              _markerChip('Cramps: ${cycle.cramps}', const Color(0xFFF1A23C)),
            ],
          ),
          if (cycle.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(cycle.notes, style: const TextStyle(color: AppColors.sage700)),
          ],
        ],
      ),
    );
  }

  Widget _cycleChartCard(List<double> values, int averageCycle) {
    final chartValues = values.isEmpty ? <double>[24, 27, averageCycle.toDouble()] : values;
    final labels = List<String>.generate(chartValues.length, (index) => 'C${index + 1}');
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cycle Pattern', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(
            'Cycle length chart with a quick view of pattern changes over time.',
            style: const TextStyle(color: AppColors.sage700),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 220,
            child: _simpleTrendChart(values: chartValues, labels: labels),
          ),
          if (values.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Preview shown until at least two cycles are logged.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _periodInsightCard(
    LifestyleController controller,
    List<PeriodLogEntry> recentEntries,
    DateTime? nextDate,
  ) {
    final latest = recentEntries.isEmpty ? null : recentEntries.first;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cycle Insight', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _miniStat('Next expected period', nextDate == null ? 'Add logs' : DateFormat('dd MMM yyyy').format(nextDate)),
          const SizedBox(height: 10),
          _miniStat('Average cycle', '${controller.averageCycleLength()} days'),
          const SizedBox(height: 10),
          _miniStat('Average period', '${controller.averagePeriodLength()} days'),
          const SizedBox(height: 14),
          Text(
            latest == null
                ? 'Start logging your period days to see personalized cycle predictions and symptom patterns.'
                : 'Latest note: ${latest.flow} flow, ${latest.mood.toLowerCase()} mood, ${latest.cramps.toLowerCase()} cramps${latest.notes.trim().isEmpty ? '' : ' | ${latest.notes}'}',
            style: const TextStyle(color: AppColors.sage700, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _simpleTrendChart({
    required List<double> values,
    required List<String> labels,
  }) {
    final max = values.reduce((a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(values[i].round().toString(), style: const TextStyle(fontSize: 11, color: AppColors.sage600)),
                  const SizedBox(height: 6),
                  Container(
                    height: 36 + ((values[i] / (max == 0 ? 1 : max)) * 110),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF29AB3), Color(0xFFCF7BE8)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(labels[i], style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _wellnessProgressCard(LifestyleController controller) {
    final habitWeek = controller.weeklyHabitProgress();
    final exerciseWeek = controller.weeklyExerciseProgress();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wellness Dashboard',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _progressRow('Habit completion', controller.habitCompletionRatioToday()),
          const SizedBox(height: 12),
          _progressRow('Diet adherence', (controller.caloriesLoggedToday() / controller.targetCaloriesForProfile()).clamp(0, 1)),
          const SizedBox(height: 12),
          _progressRow('Exercise consistency', controller.exerciseCompletionRatioToday()),
          const SizedBox(height: 16),
          Text(
            'Weekly visual',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _weeklyBars('Habits', habitWeek),
          const SizedBox(height: 12),
          _weeklyBars('Exercise', exerciseWeek),
        ],
      ),
    );
  }

  Widget _recommendationCard(
    List<String> recommendations,
    HealthAnalysisSummary recordAnalysis,
    HealthProfileData profile,
    HealthMetrics? metrics,
  ) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Adaptive Recommendations',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            'Generated from profile, health records, tracked metrics, and current performance trends.',
            style: const TextStyle(color: AppColors.sage700),
          ),
          const SizedBox(height: 12),
          for (final item in recommendations)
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
          if (recordAnalysis.insights.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Health record signals',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final item in recordAnalysis.insights.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(item, style: const TextStyle(color: AppColors.sage700)),
              ),
          ],
          if (metrics != null) ...[
            const SizedBox(height: 8),
            Text(
              'Today\'s live context: ${metrics.steps} steps, ${metrics.calories} active calories, ${metrics.heartRate} bpm.',
              style: const TextStyle(color: AppColors.sage700),
            ),
          ],
          if (profile.healthGoals.isNotEmpty)
            Text(
              'Current goals: ${profile.healthGoals.map((goal) => goal.name).join(', ')}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }

  Widget _rewardCard(LifestyleController controller, LifestyleState state) {
    final habitStreak = state.habits.isEmpty
        ? 0
        : state.habits.map((habit) => habit.currentStreak()).reduce((a, b) => a > b ? a : b);
    final reward = _rewardScore(state, controller);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Streaks & Rewards',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _miniStat('Best habit streak', '$habitStreak day${habitStreak == 1 ? '' : 's'}')),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Reward score', reward.toString())),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            reward >= 75
                ? 'Excellent consistency. Keep the same structure tomorrow.'
                : reward >= 45
                    ? 'You are building momentum. One more completed habit or workout will lift today strongly.'
                    : 'Today is still recoverable. Finish one habit, log meals, and complete one short workout.',
            style: const TextStyle(color: AppColors.sage700),
          ),
        ],
      ),
    );
  }

  Widget _smartNotificationCard(
    LifestyleController controller,
    LifestyleState state,
    HealthMetrics? metrics,
  ) {
    final reminders = state.habits.where((habit) => habit.reminderHour != null && habit.reminderMinute != null).length;
    final items = <String>[
      if (state.habits.isNotEmpty && controller.habitCompletionRatioToday() < 0.5)
        'Habit completion is low today. A missed-habit reminder would be appropriate this evening.',
      if (metrics != null && metrics.steps < 4000)
        'Activity is below target. Trigger a low-activity prompt with a short walk suggestion.',
      if (reminders == 0)
        'No habit reminders are set yet. Add at least one reminder to strengthen consistency.'
      else
        '$reminders habit reminder${reminders == 1 ? '' : 's'} currently scheduled.',
    ];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Smart Notifications',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notifications_active_outlined, size: 18, color: AppColors.sage600),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item, style: const TextStyle(color: AppColors.sage700))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _routineCard(String title, List<String> items) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.sage500,
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(items[i])),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _recentActivityCard(LifestyleState state, HealthMetrics? metrics) {
    final todayLogs = state.foodLogs.where((log) => _uiDayKey(log.loggedAt) == _uiDayKey(DateTime.now())).take(4).toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Activity Snapshot',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _miniStat(
                'Habits done',
                '${state.habits.where((habit) => habit.isCompletedOn(_uiDayKey(DateTime.now()))).length}/${state.habits.length}',
              ),
              _miniStat(
                'Workouts done',
                '${state.exercises.where((item) => item.isCompletedOn(_uiDayKey(DateTime.now()))).length}/${state.exercises.length}',
              ),
              _miniStat('Meals logged', todayLogs.length.toString()),
              _miniStat('Steps', metrics?.steps.toString() ?? '0'),
            ],
          ),
          if (todayLogs.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Recent food logs',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final log in todayLogs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('${log.mealType}: ${log.name} (${log.calories} kcal)', style: const TextStyle(color: AppColors.sage700)),
              ),
          ],
        ],
      ),
    );
  }

  Widget _mealTile(DietMeal meal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${meal.mealType}: ${meal.title}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(meal.description, style: const TextStyle(color: AppColors.sage700)),
          const SizedBox(height: 6),
          Text('${meal.calories} kcal', style: const TextStyle(color: AppColors.sage700)),
        ],
      ),
    );
  }

  Widget _progressRow(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${(value * 100).round()}%', style: const TextStyle(color: AppColors.sage700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 10,
            value: value.clamp(0, 1),
            backgroundColor: AppColors.sage100,
            color: AppColors.sage500,
          ),
        ),
      ],
    );
  }

  Widget _weeklyBars(String label, List<double> values) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final value in values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    height: 24 + (80 * value),
                    decoration: BoxDecoration(
                      color: AppColors.sage400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _metricCard(String label, String value, {double width = 180}) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.82),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sage100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.sage700, fontSize: 12)),
    );
  }

  Widget _tabChip(_LifestyleTab tab, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _tab == tab,
      onSelected: (_) => setState(() => _tab = tab),
    );
  }

  Future<void> _openHabitDialog(LifestyleController controller) async {
    final nameController = TextEditingController();
    TimeOfDay? reminder;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Habit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Habit name')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                  if (picked != null) {
                    setDialogState(() => reminder = picked);
                  }
                },
                icon: const Icon(Icons.notifications_outlined),
                label: Text(reminder == null ? 'Set reminder (optional)' : reminder!.format(context)),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                await controller.addHabit(name: nameController.text.trim(), reminderTime: reminder);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
  }

  Future<void> _openFoodLogDialog(LifestyleController controller) async {
    final nameController = TextEditingController();
    final portionController = TextEditingController(text: '1');
    String mealType = 'Breakfast';
    String unit = 'serving';
    var units = controller.supportedPortionUnitsFor('');
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Log Food'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: mealType,
                items: const ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                    .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) => setDialogState(() => mealType = value ?? 'Breakfast'),
                decoration: const InputDecoration(labelText: 'Meal'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Food item'),
                onChanged: (value) {
                  final supported = controller.supportedPortionUnitsFor(value);
                  setDialogState(() {
                    units = supported;
                    if (!units.contains(unit)) {
                      unit = units.first;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: portionController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Portion size'),
                onChanged: (_) => setDialogState(() {}),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: unit,
                items: units.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                onChanged: (value) => setDialogState(() => unit = value ?? units.first),
                decoration: const InputDecoration(labelText: 'Unit'),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Estimated calories: ${controller.estimateCalories(nameController.text, double.tryParse(portionController.text.trim()) ?? 1, unit)} kcal',
                  style: const TextStyle(color: AppColors.sage700, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final portion = double.tryParse(portionController.text.trim());
                if (nameController.text.trim().isEmpty || portion == null || portion <= 0) return;
                await controller.addFoodLog(
                  name: nameController.text.trim(),
                  mealType: mealType,
                  portionAmount: portion,
                  portionUnit: unit,
                );
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    portionController.dispose();
  }

  Future<void> _openPeriodRangeDialog(LifestyleController controller) async {
    final startController = TextEditingController();
    final endController = TextEditingController();
    final notesController = TextEditingController();
    var flow = 'Medium';
    var mood = 'Okay';
    var cramps = 'None';
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Period'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: startController,
                  decoration: const InputDecoration(
                    labelText: 'Start date',
                    helperText: 'Enter as dd/mm/yyyy',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: endController,
                  decoration: const InputDecoration(
                    labelText: 'End date',
                    helperText: 'Enter as dd/mm/yyyy',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: flow,
                  decoration: const InputDecoration(labelText: 'Flow'),
                  items: const ['Spotting', 'Light', 'Medium', 'Heavy']
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setDialogState(() => flow = value ?? 'Medium'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: mood,
                  decoration: const InputDecoration(labelText: 'Mood'),
                  items: const ['Calm', 'Okay', 'Low', 'Emotional', 'Energetic']
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setDialogState(() => mood = value ?? 'Okay'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: cramps,
                  decoration: const InputDecoration(labelText: 'Cramps'),
                  items: const ['None', 'Mild', 'Moderate', 'Severe']
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setDialogState(() => cramps = value ?? 'None'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    helperText: 'Add symptoms, cravings, energy notes, or anything helpful.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final start = _parseManualDate(startController.text.trim());
                final end = _parseManualDate(endController.text.trim());
                if (start == null || end == null) return;
                await controller.savePeriodRange(
                  startDate: start,
                  endDate: end,
                  flow: flow,
                  mood: mood,
                  cramps: cramps,
                  notes: notesController.text,
                );
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    startController.dispose();
    endController.dispose();
    notesController.dispose();
  }

  DateTime? _parseManualDate(String input) {
    try {
      return DateFormat('dd/MM/yyyy').parseStrict(input);
    } catch (_) {
      return null;
    }
  }

  int _rewardScore(LifestyleState state, LifestyleController controller) {
    final habits = (controller.habitCompletionRatioToday() * 40).round();
    final exercise = (controller.exerciseCompletionRatioToday() * 35).round();
    final diet = ((controller.caloriesLoggedToday() / controller.targetCaloriesForProfile()).clamp(0, 1) * 25).round();
    return habits + exercise + diet;
  }

  String _timeLabel(int hour, int minute) {
    final date = DateTime(2024, 1, 1, hour, minute);
    return DateFormat('hh:mm a').format(date);
  }

  String _uiDayKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(DateUtils.dateOnly(date));
  }

  Color _flowColor(String flow) {
    switch (flow.toLowerCase()) {
      case 'spotting':
        return const Color(0xFFF1A7B8);
      case 'light':
        return const Color(0xFFEA6C8F);
      case 'heavy':
        return const Color(0xFFC7436B);
      case 'medium':
      default:
        return const Color(0xFFD857A3);
    }
  }
}
