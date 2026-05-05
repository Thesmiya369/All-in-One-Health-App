# HealthBuddy AI Analysis Module

## What was added

- Hybrid AI analysis module under `lib/features/ai_analysis/`
- Structured input built from profile, health records, home metrics, and lifestyle tracking
- Rule-based logic for BMI, sleep, hydration, activity, lab-aware risk hints, and health score
- Optional OpenAI-backed backend analysis and chat through `MEDICAL_REPORT_AI_BASE_URL`
- UI sections for health score, current status, risk meter, suggestions, doctor suggestions, trend insights, weekly plan, and AI chat

## Hybrid approach

- Rule-based layer handles:
  - BMI calculation
  - basic sleep and water checks
  - low-activity detection
  - simple diabetes and heart-risk heuristics
  - health score calculation
- OpenAI layer refines the structured result into safer, clearer app-friendly output

## Safety

Every analysis result and chat reply includes:

`This is not medical advice. Please consult a healthcare professional.`

The module is designed to stay non-diagnostic and suggest doctor types rather than diagnoses.

## Backend setup

1. Go to `backend/medical-report-ai`
2. Set `OPENAI_API_KEY`
3. Optionally set `OPENAI_MODEL`
4. Run:
   `npm install`
   `npm run dev`

Then launch Flutter with:

`flutter run --dart-define=MEDICAL_REPORT_AI_BASE_URL=http://127.0.0.1:8080`

## Frontend flow

1. Open `AI Analysis`
2. Tap `Run Analysis`
3. Review health score, risks, suggestions, trends, and weekly plan
4. Ask a question in `AI Chat Assistant`
