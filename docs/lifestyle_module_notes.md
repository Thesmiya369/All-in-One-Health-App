# HealthBuddy Lifestyle & Fitness Module

## What was added

- Full Flutter lifestyle workspace under `lib/features/lifestyle/`
- Persistent habits, food logs, exercise completion, and fitness-level storage through Riverpod + Hive
- Habit checklist with streaks, progress bars, and reminder scheduling
- Personalized diet plan generation using profile goals, conditions, and tracked context
- Personalized home-friendly exercise plan based on fitness level and health conditions
- Wellness dashboard with daily and weekly progress, reward scoring, smart notifications, routines, and assistant prompts
- Integration points with profile, health records, and tracked metrics like steps, sleep, and heart rate

## Current data flow

- Profile data informs calorie targets, exercise intensity, goals, and recommendations
- Health records contribute rule-based signals such as cholesterol-related guidance
- Activity tracking contributes live context such as steps, heart rate, and sleep hours
- Lifestyle data is persisted locally in Hive and structured for later backend sync

## Sample UI flow

### Habits
1. Open `Lifestyle`
2. Go to `Habits`
3. Add a custom habit and optionally set a reminder time
4. Tick the checkbox each day to build the streak and progress bar

### Diet
1. Go to `Diet`
2. Review the generated breakfast, lunch, dinner, and snack plan
3. Use `Log Food` to add manual entries and track calories

### Exercise
1. Go to `Exercise`
2. Choose the fitness level
3. Review the generated workout plan
4. Mark each workout complete for the day

### Dashboard
1. Open `Dashboard`
2. Review habit completion, diet adherence, and exercise consistency
3. Check adaptive recommendations, reward score, and smart notification suggestions
4. Use the morning/evening routine cards and the lifestyle assistant
