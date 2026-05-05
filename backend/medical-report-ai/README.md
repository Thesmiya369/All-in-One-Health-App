# Medical Report AI Backend

Small Express backend that exposes:

- `GET /health`
- `POST /medical-report-analysis`

It is designed to work with the Flutter `MedicalReportAiService`.

## Setup

1. Open a terminal in this folder.
2. Copy `.env.example` to `.env`.
3. Set `OPENAI_API_KEY`.
4. Install dependencies:

```powershell
npm install
```

5. Start the server:

```powershell
npm run dev
```

Default server:

```text
http://localhost:8080
```

## Flutter run

Run your Flutter app with the backend URL:

```powershell
flutter run --dart-define=MEDICAL_REPORT_AI_BASE_URL=http://localhost:8080
```

If you use a physical Android phone over USB, `localhost` from the phone is not your PC. Use your machine LAN IP instead, for example:

```powershell
flutter run --dart-define=MEDICAL_REPORT_AI_BASE_URL=http://192.168.1.10:8080
```

## Request shape

`POST /medical-report-analysis`

```json
{
  "file_name": "cbc_report.jpg",
  "report_text": "Extracted OCR or report text here",
  "previous_reports": [
    {
      "file_name": "older_cbc.jpg",
      "created_at": "2026-03-10T10:30:00.000Z",
      "report_type": "lab",
      "summary": "Older summary",
      "abnormal_items": [
        {
          "name": "Glucose",
          "value": "118",
          "unit": "mg/dL",
          "status": "high",
          "meaning": "..."
        }
      ]
    }
  ]
}
```

## Response shape

```json
{
  "ok": true,
  "model": "gpt-5.2",
  "data": {
    "report_type": "lab",
    "summary": "Plain language summary",
    "findings": ["..."],
    "abnormal_items": [
      {
        "name": "Glucose",
        "value": "126",
        "unit": "mg/dL",
        "status": "high",
        "meaning": "..."
      }
    ],
    "comparison_summary": "How this report compares with earlier reports",
    "trend_highlights": ["..."],
    "recommendations": ["..."],
    "doctor_questions": ["..."],
    "safety_note": "This is informational and not a diagnosis."
  }
}
```

## Notes

- Keep your OpenAI API key only in the backend, never in Flutter.
- For production, replace `ALLOWED_ORIGIN=*` with your trusted frontend origin.
- This endpoint analyzes extracted report text.
- It can also compare the current report against previously AI-analyzed reports sent in `previous_reports`.
- You can extend it later to accept images directly.
