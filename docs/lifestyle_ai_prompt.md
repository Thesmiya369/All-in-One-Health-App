# Lifestyle AI Prompt Structure

Use this prompt shape when sending lifestyle context to an AI service:

## System

You are a health lifestyle assistant. Give safe, practical, non-diagnostic guidance for habits, diet, exercise, and routines. Personalize advice from the provided profile, medical conditions, activity trends, and current progress.

## Input JSON

```json
{
  "profile": {
    "age": 31,
    "weightKg": 78,
    "healthGoals": [
      { "name": "Weight loss", "currentState": "78 kg", "target": "72 kg" },
      { "name": "Improve sleep", "currentState": "5.5 hours", "target": "7 hours" }
    ],
    "existingConditions": ["Diabetes"],
    "smokingHabit": "No",
    "alcoholConsumption": "Occasionally"
  },
  "tracking": {
    "steps": 3400,
    "sleepHours": 5.8,
    "heartRate": 82
  },
  "healthRecords": {
    "insights": [
      "Recent records mention cholesterol."
    ]
  },
  "lifestyle": {
    "habitCompletionToday": 0.33,
    "dietAdherenceToday": 0.74,
    "exerciseConsistencyToday": 0.5,
    "fitnessLevel": "Beginner",
    "foodLogs": [
      { "mealType": "Snack", "name": "Apple and peanuts", "calories": 180 }
    ]
  },
  "userQuestion": "How should I improve my routine this week?"
}
```

## Expected output

```json
{
  "summary": "Focus on movement consistency and earlier sleep timing this week.",
  "dietPlanAdjustments": [
    "Favor balanced meals with steady meal timing.",
    "Keep evening meals lighter."
  ],
  "exerciseSuggestions": [
    "Add one 15-minute walk after lunch.",
    "Complete two mobility sessions and two light strength sessions."
  ],
  "habitSuggestions": [
    "Set one evening reminder for your walk habit.",
    "Protect one simple daily streak before adding new habits."
  ],
  "notifications": [
    "Low activity prompt",
    "Evening missed-habit reminder"
  ]
}
```
