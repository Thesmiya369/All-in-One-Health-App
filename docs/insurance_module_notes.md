# HealthBuddy Insurance Module

## What was added

- Full Flutter insurance workspace under `lib/features/insurance/`
- Persistent policy, claim, family-member, document, and alert storage through Riverpod + Hive
- Optional backend sync through `INSURANCE_API_BASE_URL`
- Document upload flow with local file copy and image preview support
- Rule-based insurance insights, expiry reminders, premium reminders, claim guidance, and family usage tracking
- Health-record linking for claims and documents

## Backend sync setup

1. Start the backend from `backend/medical-report-ai`
2. Run:
   `npm install`
   `npm run dev`
3. Launch Flutter with:
   `flutter run --dart-define=INSURANCE_API_BASE_URL=http://10.0.2.2:8080`

Android emulator note:
- Use `10.0.2.2` for localhost access from the emulator.

Windows / desktop note:
- You can use `http://127.0.0.1:8080`

## Sample UI flow

### Adding a policy
1. Open `Insurance Management`
2. Choose `Add Policy`
3. Fill insurer, policy number, holder, dates, coverage, premium, and family members
4. Attach policy PDFs and insurance card images
5. Save policy and auto-schedule renewal / premium reminders

### Uploading documents
1. Open the policy or claim flow
2. Pick PDFs or images
3. Files are copied into app storage and linked to the chosen policy or claim
4. Open the `Documents` tab to preview image files or open stored documents

### Tracking claims
1. Open `Claims`
2. Create a claim against an existing policy
3. Select the covered family member
4. Link medical records from the Health Records module
5. Attach bills and supporting files
6. Monitor Pending / Approved / Rejected state with step-by-step guidance

### Viewing the dashboard
1. Open `Dashboard`
2. Review total, used, and remaining coverage
3. Check smart insights, reminders, and claim guidance
4. Use the hospital integration card as the entry point for future network-hospital search

## Example seed data

- Star Health family policy with expiring renewal window
- HDFC Ergo backup policy
- Approved and pending claims
- Policy document, insurance card, and claim bill records
