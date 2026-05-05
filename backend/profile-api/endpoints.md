# Health Profile API

`GET /api/profile`
- Return the current structured health profile.

`POST /api/profile`
- Create or replace the health profile.

`PATCH /api/profile`
- Update one or more profile sections.

`GET /api/profile/summary`
- Return summary cards, completion state, and last updated date.

`GET /api/profile/ai-context`
- Return profile + linked health-record/activity preferences for AI analysis.

## Example JSON

```json
{
  "fullName": "Aarav Sharma",
  "age": 31,
  "gender": "Male",
  "heightCm": 174,
  "weightKg": 78,
  "bloodGroup": "B+",
  "smokingHabit": "No",
  "alcoholConsumption": "Occasionally",
  "existingConditions": ["Thyroid"],
  "otherCondition": "",
  "allergies": "Dust allergy",
  "medications": ["Levothyroxine"],
  "familyHistory": [
    { "condition": "Diabetes", "relationship": "Father" }
  ],
  "familyHistoryNone": false,
  "includeHealthRecordsForAi": true,
  "includeActivityTrackingForAi": true,
  "includeSleepMetrics": true,
  "includeWaterTracking": true,
  "includeStepTracking": true,
  "healthGoals": ["Improve sleep", "General fitness"],
  "lastUpdated": "2026-03-25T09:30:00.000Z"
}
```
