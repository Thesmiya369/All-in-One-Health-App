# Lifestyle & Fitness API

`GET /api/lifestyle/dashboard`
- Return dashboard cards, weekly progress, reward score, routines, and adaptive recommendations.

`GET /api/lifestyle/habits`
- Return custom habits with reminder settings and streak summary.

`POST /api/lifestyle/habits`
- Create a habit.

`PATCH /api/lifestyle/habits/:habitId`
- Update habit name or reminder settings.

`POST /api/lifestyle/habits/:habitId/toggle`
- Mark a habit completed or incomplete for a specific date.

`GET /api/lifestyle/diet-plan`
- Generate or return the current daily meal plan from profile, health conditions, and activity context.

`POST /api/lifestyle/food-logs`
- Add a manual food log entry with meal type and calories.

`GET /api/lifestyle/food-logs?date=2026-03-25`
- Return logged meals and calorie totals for one day.

`GET /api/lifestyle/exercises`
- Return the generated workout plan for the current fitness level.

`POST /api/lifestyle/exercises/:exerciseId/toggle`
- Mark an exercise complete or incomplete for a specific date.

`PATCH /api/lifestyle/preferences`
- Update fitness level, reminder preferences, or notification settings.

`POST /api/lifestyle/assistant`
- Accept a user question and return a lifestyle-focused assistant answer using profile and tracked context.

## Example dashboard response

```json
{
  "rewardScore": 68,
  "habitCompletion": 0.67,
  "dietAdherence": 0.74,
  "exerciseConsistency": 0.5,
  "weeklyHabitProgress": [0.5, 0.75, 1.0, 0.5, 0.75, 0.5, 0.67],
  "weeklyExerciseProgress": [0.0, 0.33, 0.67, 0.33, 0.67, 0.33, 0.5],
  "morningRoutine": [
    "Hydrate after waking",
    "5-minute mobility session",
    "Check today's top habit",
    "Eat a balanced breakfast"
  ],
  "eveningRoutine": [
    "Review habit checklist",
    "Log meals and total calories",
    "Mark exercise completion",
    "Prepare for consistent sleep timing"
  ],
  "recommendations": [
    "Activity is low today. Add a 10 to 15 minute walk to improve movement consistency.",
    "Use balanced meals with consistent timing to support blood sugar stability."
  ]
}
```
