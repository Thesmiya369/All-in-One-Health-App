# HealthBuddy Insurance API

## Implemented now

`GET /api/insurance/health`
- Returns backend health and record counts.

`GET /api/insurance/state`
- Returns the full insurance state bundle used by the Flutter app.

`PUT /api/insurance/state`
- Replaces the full insurance state bundle and persists it on the backend.

## Core endpoints

`GET /api/insurance/dashboard`
- Returns total coverage, used amount, remaining amount, expiring policies, pending claims, rejected claims, and insight cards.

`GET /api/insurance/policies`
- Returns all policies with embedded family members and document counts.

`POST /api/insurance/policies`
- Creates a policy.

`PATCH /api/insurance/policies/:policyId`
- Updates a policy and covered family members.

`DELETE /api/insurance/policies/:policyId`
- Deletes a policy with linked claims and documents.

`GET /api/insurance/claims`
- Returns claims with policy reference, member info, linked records, and document metadata.

`POST /api/insurance/claims`
- Creates a claim.

`PATCH /api/insurance/claims/:claimId`
- Updates claim amount, status, notes, linked records, or member assignment.

`DELETE /api/insurance/claims/:claimId`
- Deletes a claim and claim documents.

`POST /api/insurance/documents`
- Multipart upload endpoint for policy documents, insurance cards, claim bills, and supporting files.

`GET /api/insurance/documents`
- Lists documents with policy and claim references.

`GET /api/insurance/documents/:documentId/download`
- Downloads the original stored file.

`GET /api/insurance/documents/:documentId/preview`
- Returns preview metadata or image bytes when available.

`GET /api/insurance/alerts`
- Returns expiry and premium reminders.

`POST /api/insurance/hospitals/search`
- Request body: location, radiusKm, insurerName.
- Prepared for Google Maps + insurer network-hospital integration.

## Example policy payload

```json
{
  "companyName": "Star Health",
  "policyNumber": "SH-2026-7781",
  "policyHolderName": "Arjun Mehta",
  "coverageAmount": 500000,
  "premiumAmount": 18500,
  "startDate": "2025-08-01",
  "expiryDate": "2026-08-01",
  "premiumDueDate": "2026-07-22",
  "notes": "Corporate top-up plan",
  "familyMembers": [
    { "name": "Arjun Mehta", "relationship": "Self" },
    { "name": "Nisha Mehta", "relationship": "Spouse" }
  ]
}
```

## Example claim payload

```json
{
  "policyId": "policy_001",
  "memberId": "member_002",
  "hospitalName": "Apollo Hospital",
  "claimAmount": 120000,
  "claimDate": "2026-03-10",
  "status": "pending",
  "notes": "Appendectomy claim",
  "linkedHealthRecords": [
    { "healthRecordId": "record_15", "title": "Hospital Bill" },
    { "healthRecordId": "record_16", "title": "Discharge Summary" }
  ]
}
```
