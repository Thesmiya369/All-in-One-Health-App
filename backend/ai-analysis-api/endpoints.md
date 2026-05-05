# AI Analysis API

`POST /health-analysis`
- Accepts structured health input plus a rule-based seed result.
- Returns a hybrid OpenAI + rule-based health analysis response.

`POST /health-analysis/chat`
- Accepts structured health input, current analysis context, and a user question.
- Returns a safe, non-diagnostic chat response.

## Example request

```json
{
  "input": {
    "profile": {
      "age": 22,
      "weight_kg": 70,
      "bmi": 26.1
    },
    "activity_data": {
      "daily_activity": {
        "steps": 3200
      }
    }
  },
  "rule_based_result": {
    "health_score": 68,
    "summary": "Rule-based analysis generated from current data."
  }
}
```

## Example analysis response

```json
{
  "health_score": 72,
  "summary": "Your recent health signals suggest a few areas to improve, especially activity and sleep consistency.",
  "current_health_status": [
    "Your BMI is in the overweight range.",
    "Your sleep is below recommended levels."
  ],
  "risk_prediction": [
    {
      "name": "Diabetes",
      "level": "Medium",
      "reason": "Family history and current lifestyle suggest a higher general risk."
    }
  ],
  "lifestyle_suggestions": [
    "Increase your daily walking target gradually.",
    "Aim for a more consistent bedtime."
  ],
  "doctor_suggestions": [
    "General physician",
    "Dietician"
  ],
  "trend_insights": [
    "Your hydration trend is improving compared with earlier this week."
  ],
  "weekly_plan": {
    "diet": ["Build meals around fiber and hydration."],
    "exercise": ["Add 4 short walks this week."],
    "sleep": ["Keep a consistent bedtime on most nights."]
  },
  "disclaimer": "This is not medical advice. Please consult a healthcare professional."
}
```
