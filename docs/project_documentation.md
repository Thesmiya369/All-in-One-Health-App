# All-in-One Health App
## Professional Project Documentation for University Submission

## 1. Project Title
All-in-One Health App: A Cross-Platform Smart Health Management System Using Flutter, Riverpod, Hive, Health APIs, Bluetooth, OCR, and AI-Assisted Analysis

## 2. Abstract
The All-in-One Health App is a cross-platform mobile-first healthcare assistance system developed in Flutter. The project integrates personal health profile management, live health metric tracking, medical record storage, medical report scanning, AI-assisted analysis, medication reminders, lifestyle planning, emergency support, wearable device connectivity, and insurance management within a single unified application.

The application combines offline-first local persistence using Hive with optional backend synchronization using REST APIs and AI-enabled services. The system is designed to help users organize their health information, monitor daily wellness, receive reminders, and gain understandable insights from complex medical data. The architecture follows a modular feature-based Flutter structure using Riverpod for state management and GoRouter for navigation. The project demonstrates practical use of modern mobile engineering, healthcare data organization, user-centered design, and hybrid intelligence where rule-based logic is combined with optional AI-backed backend analysis.

## 3. Motivation
Many users manage their health information across disconnected systems such as wearable apps, prescription papers, PDF reports, hospital files, reminder apps, and insurance documents. This fragmentation creates several problems:

- Health records are scattered and difficult to retrieve during consultations or emergencies.
- Users often fail to maintain medication, appointment, and vaccination schedules.
- Medical reports are difficult for non-technical users to understand.
- Lifestyle habits, activity tracking, and clinical records are rarely connected in one place.
- Insurance policies and claims are often poorly organized, leading to missed renewals and delayed claims.
- Emergency contacts and health context are not readily accessible when urgently needed.

This project was motivated by the need to build a single digital health companion that organizes, tracks, interprets, and supports healthcare workflows in an accessible and practical way.

## 4. Problem Statement
There is a need for an integrated health application that can:

- maintain structured personal health information,
- store and search medical records,
- track activity and wellness metrics,
- provide reminder-based medication and appointment support,
- assist users in interpreting medical reports safely,
- support wearable connectivity,
- help organize health insurance workflows,
- and remain usable even when backend services are unavailable.

## 5. Objectives
### 5.1 Primary Objective
To design and develop a unified health management application that combines wellness tracking, medical record organization, healthcare reminders, AI-assisted health interpretation, emergency response support, and insurance management in a single system.

### 5.2 Specific Objectives
- To create a secure login and role-based access system for user and admin access.
- To store and manage structured health profile information.
- To collect live or cached health metrics such as steps, heart rate, calories, blood oxygen, sleep, and water intake.
- To maintain searchable health records with OCR text and export functionality.
- To scan and analyze medical reports using local parsing and optional AI backend support.
- To generate health insights using a hybrid rule-based plus AI approach.
- To manage medication schedules, appointments, and vaccination reminders.
- To support personalized lifestyle planning and adherence tracking.
- To manage emergency contacts and emergency call/SMS triggers.
- To support wearable device discovery and BLE connectivity.
- To organize insurance policies, claims, documents, and expiry/premium reminders.
- To provide an architecture that works offline first and optionally synchronizes with backend services.

## 6. Scope of the Project
### Included Scope
- Android, Windows, Web, Linux, and macOS Flutter target support at project level
- User authentication with admin role support
- Health dashboard with metric history and targets
- Profile module with AI context preferences
- Health records and report management
- Report scanning with OCR and structured interpretation
- AI-based health analysis and AI chat
- Medication, appointment, and vaccination management
- Lifestyle and fitness planning
- Emergency contact workflow
- Bluetooth wearable integration
- Insurance module with optional backend sync
- Local notifications and background sync

### Excluded or Partially Implemented Scope
- Full production-grade cloud authentication
- End-to-end cloud database implementation for every module
- Full HL7/FHIR healthcare interoperability
- Clinical diagnosis or decision support
- Full production security hardening and encryption-at-rest
- Full automated testing coverage

## 7. Development Tools and Technology Stack
| Layer | Technology |
|---|---|
| Frontend | Flutter |
| Language | Dart |
| State Management | Flutter Riverpod |
| Navigation | GoRouter |
| Local Storage | Hive |
| Networking | Dio |
| Health Data | `health` plugin |
| Bluetooth | `flutter_blue_plus` |
| Notifications | `flutter_local_notifications` |
| Background Jobs | `workmanager` |
| OCR / Scanning | `google_mlkit_text_recognition`, `mobile_scanner`, `image_picker`, `file_picker` |
| File Export | `pdf`, `printing`, `excel` |
| Backend Runtime | Node.js + Express |
| AI Backend | OpenAI via backend service |
| Firebase | Firebase Core initialized; no heavy business use observed in current codebase |

## 8. System Architecture
The project follows a modular Flutter architecture with feature-based separation. The main application initializes Firebase, Hive, notifications, and Workmanager, and then launches a Riverpod-powered `MaterialApp.router`.

### 8.1 Architectural Style
- Presentation layer: Flutter screens and widgets
- State layer: Riverpod `StateNotifier`, `Provider`, and `StreamProvider`
- Domain/data layer: controllers, repositories, and service classes
- Persistence layer: Hive local storage and optional REST backends
- Integration layer: device APIs, Bluetooth, health APIs, OCR, notifications, and AI backend

### 8.2 Core Architectural Characteristics
- Offline-first local persistence
- Optional backend synchronization via environment-configured APIs
- Feature-based code organization
- Hybrid intelligence using rule-based and AI-generated outputs
- Modular integration with health sensors and external services

### 8.3 High-Level Architecture
```mermaid
flowchart TD
    U[User] --> UI[Flutter UI Screens]
    UI --> SM[Riverpod State Management]
    SM --> HS[Hive Local Storage]
    SM --> INT[Device and Platform Integrations]
    SM --> API[Optional REST APIs]
    INT --> HAPI[Health API / Health Connect]
    INT --> BLE[Bluetooth Wearables]
    INT --> OCR[ML Kit OCR / Scanner]
    INT --> NOTIF[Local Notifications]
    INT --> BG[Workmanager Background Sync]
    API --> AI[AI Backend]
    API --> INS[Insurance Backend]
    API --> PROF[Profile Backend]
```

## 9. Codebase Structure
```text
lib/
  core/
    constants/
    storage/
    theme/
    utils/
    widgets/
  features/
    admin/
    ai_analysis/
    auth/
    bluetooth/
    dashboard/
    emergency/
    health_records/
    insurance/
    lab_reports/
    lifestyle/
    medication/
    notifications/
    profile/
    reports/
  models/
  services/
  app_router.dart
  main.dart

backend/
  ai-analysis-api/
  insurance-api/
  lifestyle-api/
  medical-report-ai/
  profile-api/
```

## 10. Major Modules and Functional Analysis
### 10.1 Authentication Module
The authentication module is implemented locally using Hive-backed persistence. User registration stores password hashes and salts, and role-based access distinguishes standard users from admin users.

Key observations:
- Passwords are hashed using SHA-256 with salt.
- Current logged-in user is persisted using email reference.
- An admin seed account is automatically created.
- Route guarding is implemented in `app_router.dart`.

Major files:
- `lib/features/auth/data/auth_local_data_source.dart`
- `lib/features/auth/data/auth_repository.dart`
- `lib/features/auth/presentation/auth_controller.dart`
- `lib/features/auth/domain/user.dart`

### 10.2 Dashboard and Health Metrics Module
The dashboard aggregates health and wellness metrics including steps, heart rate, calories, blood oxygen, sleep, and water intake. Live or cached metric updates are collected through `HealthService` and synchronized into `HomeController`.

Capabilities:
- Live metrics stream
- Cached metrics fallback
- Daily, weekly, monthly charts
- User-defined targets
- Progress visualization
- Alert generation for abnormal heart rate

Major files:
- `lib/features/dashboard/presentation/dashboard_screen.dart`
- `lib/features/dashboard/data/health_repository.dart`
- `lib/features/dashboard/data/home_controller.dart`
- `lib/services/health_service.dart`

### 10.3 Profile Module
The profile module captures structured health information in a guided 6-step wizard.

Wizard steps:
1. Basic Information
2. Lifestyle Details
3. Medical History
4. Family Medical History
5. Health Data Connections
6. Health Goals

Stored profile data includes:
- Demographics
- Blood group
- Conditions
- Allergies
- Medications
- Family history
- AI-sharing preferences
- Health goals

The module supports optional backend sync.

Major files:
- `lib/features/profile/presentation/profile_screen.dart`
- `lib/features/profile/data/profile_controller.dart`
- `lib/features/profile/data/profile_api_service.dart`

### 10.4 Health Records and Reports Module
This module stores medical records in categorized folders and supports OCR-based searchable file storage. Users can add reports, upload attachments, search records, export data, and view trend summaries.

Core features:
- Category-based record organization
- Custom folders
- OCR text indexing
- Trend insights from numeric lab values
- Search ranking over titles, OCR text, doctor, facility, tags
- Export to CSV, Excel, and PDF

Record categories:
- Lab Reports
- Surgeries
- Prescriptions
- Medicine List
- Certificates
- Consultations
- Imaging
- Other

Major files:
- `lib/services/health_documents_service.dart`
- `lib/features/health_records/presentation/health_records_screen.dart`

### 10.5 Lab Report Scanner Module
The lab report scanning module uses OCR and heuristic parsing to identify report type and extract clinically relevant values from uploaded files or scanned images.

Detected report types:
- Lab report
- ECG
- Imaging
- Prescription
- Consultation
- Unknown

Extracted insights include:
- Hemoglobin
- Cholesterol
- Glucose
- Creatinine
- Platelets
- WBC

This module provides immediate local interpretation even when backend AI is unavailable.

Major files:
- `lib/services/lab_report_scan_service.dart`
- `lib/features/lab_reports/presentation/lab_report_scan_screen.dart`

### 10.6 AI Analysis Module
The AI Analysis module builds a structured health input from profile, dashboard, lifestyle data, and health records. It first generates a rule-based analysis and then optionally refines that using a backend AI service.

Outputs include:
- Health score
- Current health status
- Risk prediction
- Lifestyle suggestions
- Doctor suggestions
- Trend insights
- Weekly plan
- AI chat response
- Safety disclaimer

This is a hybrid design:
- Local logic ensures the feature still works offline or without backend
- Backend AI improves explanation quality and personalization

Major files:
- `lib/features/ai_analysis/data/ai_analysis_controller.dart`
- `lib/features/ai_analysis/data/ai_analysis_service.dart`
- `lib/features/ai_analysis/presentation/ai_analysis_screen.dart`
- `backend/medical-report-ai/server.mjs`

### 10.7 Medication and Reminder Module
The medication module manages:
- recurring medication reminders,
- appointment reminders,
- vaccination reminders.

Data is stored locally in Hive and scheduled through local notifications.

Features:
- Add/edit/delete medications
- Schedule time-based recurring medication notifications
- Add appointments and vaccination reminders
- Push corresponding health alerts into the notifications center

Major files:
- `lib/features/medication/presentation/medication_screen.dart`
- `lib/services/notifications_service.dart`
- `lib/services/health_alerts_service.dart`

### 10.8 Notifications Center
This module consolidates reminders and alert events generated from medication, appointments, vaccinations, and health events.

Capabilities:
- Notification badge count
- Read/unread status
- Alert severity markers
- Chronological display

Major files:
- `lib/features/notifications/presentation/notifications_screen.dart`
- `lib/services/health_alerts_service.dart`

### 10.9 Lifestyle and Fitness Module
The lifestyle module supports daily wellness planning and adherence tracking.

Tracked entities:
- Habits
- Food logs
- Diet meals
- Exercise entries
- Period logs
- Fitness level

Generated or computed features:
- Reward score
- Weekly progress
- Morning/evening routine
- Personalized recommendations
- Diet plan
- Exercise plan
- Lifestyle assistant prompts

The module integrates profile data, health records, and dashboard activity.

Major files:
- `lib/features/lifestyle/data/lifestyle_controller.dart`
- `lib/features/lifestyle/presentation/lifestyle_screen.dart`

### 10.10 Emergency Module
The emergency module manages:
- emergency contacts,
- default emergency message,
- direct call trigger,
- optional SMS trigger,
- pre-seeded emergency service numbers.

System-seeded emergency entries include:
- 112
- 108
- 100
- 101

Major files:
- `lib/services/emergency_contacts_service.dart`
- `lib/features/emergency/presentation/emergency_screen.dart`

### 10.11 Bluetooth and Wearable Device Module
This module supports Bluetooth Low Energy scanning and wearable connection.

Features:
- Enable Bluetooth
- Request location access
- Scan nearby devices
- Connect to BLE devices
- Discover services and characteristics
- Read heart rate, SpO2, and step-related characteristics when supported
- Show connection history and RSSI

Fallback behavior:
- On unsupported platforms, mock readings are generated

Major files:
- `lib/services/bluetooth_service.dart`
- `lib/services/device_service.dart`
- `lib/features/bluetooth/presentation/device_controller.dart`
- `lib/features/bluetooth/presentation/bluetooth_screen.dart`

### 10.12 Insurance Module
The insurance module is one of the most advanced business modules in the project. It manages:
- policies,
- family members,
- claims,
- uploaded policy and claim documents,
- expiry and premium reminders,
- coverage summary and guidance.

Features:
- Add/update/delete policy
- Add/update/delete claim
- Link claim with health records
- Upload policy docs, cards, claim bills, supporting files
- Auto-generate alerts for expiry and premium due dates
- Optional backend sync

Major files:
- `lib/features/insurance/data/insurance_controller.dart`
- `lib/features/insurance/data/insurance_api_service.dart`
- `lib/features/insurance/domain/insurance_models.dart`
- `lib/features/insurance/presentation/insurance_screen.dart`

### 10.13 Admin Module
The admin module provides role-restricted operational views and controls.

Capabilities:
- View user list
- Toggle platform settings
- Review flagged users and audit events
- Review alerts and device stability metrics
- Promote or update user roles

Note:
This module is operational at UI/state level, but a complete server-backed admin panel is not yet present.

Major files:
- `lib/features/admin/presentation/admin_screen.dart`
- `lib/features/admin/presentation/admin_controller.dart`

## 11. Navigation Design
Routing is handled using `GoRouter`, with a shell layout wrapped by `AppShell`.

Top-level routes include:
- `/dashboard`
- `/profile`
- `/health-records`
- `/lab-report-scanner`
- `/sync-log`
- `/ai-analysis`
- `/medication`
- `/lifestyle`
- `/emergency`
- `/insurance`
- `/notifications`
- `/devices`
- `/admin`

Authentication behavior:
- Unauthenticated users are redirected to `/login`
- Admin pages are blocked for non-admin users

Current back behavior:
- Pushed subpages return to previous screen
- Android back returns to Home from non-home top-level screens
- App exits only when already on Home

## 12. Data Flow Diagrams
### 12.1 Context-Level DFD
```mermaid
flowchart LR
    User --> App[All-in-One Health App]
    Wearables --> App
    HealthPlatform[Health API / Health Connect] --> App
    OCRTools[Scanner / OCR] --> App
    App --> LocalDB[Hive Local Storage]
    App --> AIBackend[AI Backend]
    App --> InsuranceBackend[Insurance Backend]
    App --> ProfileBackend[Profile Backend]
    App --> Notifications[Local Notifications]
    App --> EmergencyServices[Phone / SMS Services]
```

### 12.2 Level-1 DFD
```mermaid
flowchart TD
    U[User] --> A1[Authentication]
    U --> A2[Profile Management]
    U --> A3[Health Dashboard]
    U --> A4[Health Records]
    U --> A5[Report Scanner]
    U --> A6[AI Analysis]
    U --> A7[Medication and Alerts]
    U --> A8[Lifestyle Tracking]
    U --> A9[Emergency Module]
    U --> A10[Insurance Module]
    U --> A11[Device Connectivity]

    A1 --> D1[(Auth Box)]
    A2 --> D2[(Health Box)]
    A3 --> D2
    A4 --> D2
    A5 --> D2
    A6 --> D2
    A7 --> D2
    A8 --> D2
    A9 --> D2
    A10 --> D2
    A11 --> D2

    A3 --> E1[Health API]
    A11 --> E2[Bluetooth Devices]
    A5 --> E3[OCR / ML Kit]
    A6 --> E4[AI Backend]
    A10 --> E5[Insurance Backend]
    A2 --> E6[Profile Backend]
    A7 --> E7[Notification Service]
    A9 --> E8[Phone / SMS]
```

## 13. Database Design
The application uses two data persistence strategies:

1. Local storage using Hive
2. Optional backend relational schemas documented in SQL files

### 13.1 Local Storage Design (Hive)
Two Hive boxes are used centrally:
- `auth_box`
- `health_box`

#### `auth_box` keys
| Key | Purpose |
|---|---|
| `users` | Stores user list |
| `current_user_email` | Stores active session user |
| `current_user` | Legacy fallback key |

#### `health_box` major keys
| Key | Purpose |
|---|---|
| `latest` | Latest health metrics snapshot |
| `sync_log` | Live/background sync log |
| `health_profile_data` | Structured profile |
| `home_metric_targets` | Dashboard targets |
| `home_metric_points` | Dashboard time-series |
| `health_document_records` | Health record entries |
| `health_document_custom_folders` | Custom record folders |
| `medication_items` | Medication schedule list |
| `appointment_items` | Appointment list |
| `vaccination_items` | Vaccination list |
| `health_alert_items` | Notifications center alerts |
| `lifestyle_habits` | Habit entries |
| `lifestyle_food_logs` | Food logs |
| `lifestyle_exercises` | Exercise entries |
| `lifestyle_period_logs` | Period log entries |
| `lifestyle_fitness_level` | User fitness level |
| `emergency_contacts` | Emergency contact list |
| `emergency_default_contact` | Default emergency contact |
| `emergency_default_message` | Default emergency SMS |
| `insurance_policies` | Insurance policies |
| `insurance_claims` | Insurance claims |
| `insurance_documents` | Insurance documents |
| `insurance_alerts` | Insurance reminder alerts |
| `medical_report_ai_history` | AI report analysis history |

### 13.2 Main Local Entities
| Entity | Important Fields |
|---|---|
| `UserProfile` | id, name, email, phone, passwordHash, salt, role |
| `HealthProfileData` | fullName, age, gender, heightCm, weightKg, bloodGroup, conditions, goals, AI preferences |
| `HomeMetricPoint` | timestamp, steps, heartRate, calories, waterMl, sleepMinutes |
| `HealthDocumentRecord` | id, title, category, recordedAt, doctor, facility, notes, numericEntries, attachments |
| `MedicationItem` | name, dosage, frequency, time |
| `AppointmentItem` | title, type, dateTime |
| `VaccinationItem` | name, dateTime |
| `HabitEntry` | habit configuration and completion |
| `FoodLogEntry` | meal and calorie log |
| `ExerciseEntry` | workout completion state |
| `InsurancePolicy` | company, number, holder, coverage, premium, dates |
| `InsuranceClaim` | policyId, hospital, amount, date, status |
| `InsuranceDocument` | fileName, kind, storagePath, policy/claim linkage |

### 13.3 Backend Relational Schema
The backend SQL files define future-ready normalized schemas.

#### Profile Database Schema
Tables observed in `backend/profile-api/schema.sql`:
- `health_profiles`
- `health_profile_conditions`
- `health_profile_medications`
- `health_profile_family_history`
- `health_profile_goals`

#### Insurance Database Schema
Tables observed in `backend/insurance-api/schema.sql`:
- `policies`
- `family_members`
- `claims`
- `documents`
- `claim_health_records`

Indexes are defined for expiry date, claim status, and document linkage fields.

### 13.4 ER Model Summary
```mermaid
erDiagram
    HEALTH_PROFILES ||--o{ HEALTH_PROFILE_CONDITIONS : has
    HEALTH_PROFILES ||--o{ HEALTH_PROFILE_MEDICATIONS : has
    HEALTH_PROFILES ||--o{ HEALTH_PROFILE_FAMILY_HISTORY : has
    HEALTH_PROFILES ||--o{ HEALTH_PROFILE_GOALS : has

    POLICIES ||--o{ FAMILY_MEMBERS : covers
    POLICIES ||--o{ CLAIMS : owns
    POLICIES ||--o{ DOCUMENTS : stores
    CLAIMS ||--o{ DOCUMENTS : stores
    CLAIMS ||--o{ CLAIM_HEALTH_RECORDS : links
```

## 14. API Design Summary
### 14.1 Implemented or Partially Implemented Backend Endpoints
#### AI Backend
- `GET /health`
- `POST /medical-report-analysis`
- `POST /health-analysis`
- `POST /health-analysis/chat`

#### Insurance Backend
- `GET /api/insurance/health`
- `GET /api/insurance/state`
- `PUT /api/insurance/state`

### 14.2 Documented Future/Planned Endpoints
From backend documentation files:
- Profile API endpoints
- Lifestyle API endpoints
- Extended Insurance API endpoints
- AI analysis API endpoints

Important note:
The codebase contains documentation for multiple API contracts, but the Node backend currently observed in `backend/medical-report-ai/server.mjs` explicitly implements AI endpoints and insurance-state endpoints. Other APIs appear to be designed or planned, not fully implemented in this repository snapshot.

## 15. Workflow of the Application
### 15.1 User Workflow
1. User signs up or logs in.
2. User reaches the dashboard.
3. User completes the health profile wizard.
4. App starts collecting health metrics from device APIs where available.
5. User can add health records manually or through scanning.
6. OCR text is extracted and records become searchable.
7. User can run AI analysis using profile, records, lifestyle, and activity data.
8. User receives suggestions, weekly plans, and safe AI chat responses.
9. User can schedule medications, appointments, and vaccines.
10. Notifications and alerts are generated.
11. User can manage emergency contacts, insurance records, and wearable devices.

### 15.2 Report Scanning Workflow
1. User uploads or scans a report.
2. OCR extracts text from the image/document.
3. Local parser detects report type and structured metrics.
4. Optional AI backend compares with prior analyses and returns a richer explanation.
5. Result is stored in local AI history and can inform future comparisons.

### 15.3 Insurance Workflow
1. User adds policy details.
2. User uploads policy documents and cards.
3. Alerts are automatically generated for premium due and expiry.
4. User creates a claim and attaches documents and linked health records.
5. Dashboard summarizes total, used, and remaining coverage.

## 16. Agile Sprint Planning Table
The repository does not contain explicit sprint logs, so the following sprint plan is inferred from module boundaries and implementation order visible in the codebase. This table is suitable for university documentation.

| Sprint | Duration | Major Goal | Deliverables |
|---|---|---|---|
| Sprint 1 | Week 1 | Project setup and core architecture | Flutter app scaffold, Riverpod setup, GoRouter setup, Hive initialization, theme, app shell |
| Sprint 2 | Week 2 | Authentication and role management | Login, signup, local auth repository, session persistence, admin seed user |
| Sprint 3 | Week 3 | Dashboard and health metrics | Health service integration, cached metrics, chart-ready home controller, targets, alerts |
| Sprint 4 | Week 4 | Profile and user context | Multi-step health profile wizard, local persistence, optional profile API sync |
| Sprint 5 | Week 5 | Health records and file management | Categorized records, OCR search support, custom folders, export features |
| Sprint 6 | Week 6 | Report scanner and AI report explanation | OCR scan pipeline, report-type detection, metric extraction, AI report backend |
| Sprint 7 | Week 7 | AI health analysis module | Structured analysis input, rule-based health score, hybrid backend AI, chat assistant |
| Sprint 8 | Week 8 | Medication and notification system | Medication reminders, appointments, vaccinations, notifications center |
| Sprint 9 | Week 9 | Lifestyle and wellness planning | Habit tracking, food logs, exercise plans, period logs, reward scoring |
| Sprint 10 | Week 10 | Insurance and emergency modules | Insurance policy/claim/document management, emergency contact calling/SMS |
| Sprint 11 | Week 11 | Bluetooth and device integration | BLE scanning, pairing support, device management UI, RSSI/status handling |
| Sprint 12 | Week 12 | Admin panel and documentation | Admin dashboards, controls, stabilization, project report preparation |

## 17. Testing and Validation
### 17.1 Testing Present in Repository
The formal automated test coverage currently present in the repository is minimal. The observed test file is:
- `test/widget_test.dart`

This file currently contains only a basic sanity test:
- verifies `2 + 2 == 4`

### 17.2 Practical Validation Observed in the Code
Although automated tests are limited, the implementation contains strong evidence of manual and functional validation through:
- input forms with validation logic,
- error handling and fallback messages,
- offline fallback behavior,
- backend connectivity guards,
- notification scheduling checks,
- navigation safeguards,
- search and export workflows,
- local storage persistence and reload behavior.

### 17.3 Recommended Test Categories for Report
For university submission, the following test strategy is appropriate.

#### Unit Testing
- Auth repository hashing and login validation
- Profile serialization/deserialization
- Health record search scoring
- Rule-based AI health score generation
- Insurance alert generation
- Lab report metric extraction

#### Integration Testing
- Hive load/save cycles
- Health service to dashboard sync
- Record upload to OCR to searchable storage
- Insurance state sync with backend
- Reminder creation to notification generation

#### System Testing
- End-to-end login to dashboard flow
- Profile creation to AI analysis flow
- Health record upload to export flow
- Medication scheduling to notifications center flow
- Insurance policy creation to claim linkage flow
- Bluetooth scan to connection flow

### 17.4 Sample Test Cases
| Test ID | Module | Input / Action | Expected Result |
|---|---|---|---|
| TC-01 | Auth | Register new user | User account saved and session started |
| TC-02 | Auth | Login with wrong password | Error message shown |
| TC-03 | Profile | Save 6-step profile | Profile persisted in Hive |
| TC-04 | Dashboard | Health API available | Metrics loaded and chart updated |
| TC-05 | Records | Search OCR keyword | Matching record appears at top |
| TC-06 | Scanner | Upload CBC report | Report type and values extracted |
| TC-07 | AI Analysis | Run analysis without backend | Rule-based result displayed |
| TC-08 | Medication | Add medication reminder | Notification scheduled |
| TC-09 | Emergency | Trigger default emergency | Phone call and optional SMS launched |
| TC-10 | Insurance | Add policy nearing expiry | Expiry alert generated |
| TC-11 | Bluetooth | Scan with permissions granted | Nearby BLE devices listed |
| TC-12 | Notifications | Open notifications center | Alerts marked as read |

### 17.5 Validation Summary
The project is functionally rich and demonstrates strong module-level implementation, but full academic-quality automated testing is not yet present. For submission, it is accurate to state that:
- manual validation and feature-level testing are substantial,
- automated testing is currently limited,
- future work should strengthen test automation.

## 18. Security, Privacy, and Safety Considerations
### Security Measures Present
- Password hashing with salt
- Role-based admin access
- Local session persistence
- Backend API key kept on backend, not in Flutter app
- Optional bearer token support for AI backend

### Healthcare Safety Measures Present
- AI outputs include non-diagnostic disclaimers
- Analysis suggests doctor categories, not diagnoses
- OCR parsing falls back conservatively when unclear
- Backend AI prompts explicitly prohibit diagnosis and invention of data

### Privacy Risks / Gaps
- Local Hive data is not visibly encrypted in current implementation
- No advanced access logging for all modules
- No consent management flow for medical data sharing
- Firebase is initialized but not used as a full secure data platform

## 19. Strengths of the Project
- Strong modular architecture
- Broad healthcare feature coverage
- Offline-first design with backend optionality
- Good real-world practicality
- Integrates mobile hardware and healthcare-adjacent APIs
- Demonstrates AI integration with safety-aware fallback
- Includes both wellness and administrative/insurance perspectives

## 20. Limitations
- Automated tests are minimal
- Some backend APIs are documented rather than fully implemented
- Authentication is local, not enterprise-grade
- No full clinical interoperability standard implementation
- Some modules are UI-rich but not fully cloud-backed
- Windows/Android build stability needs environment tuning
- Local data encryption is not visible in current code

## 21. Future Enhancements
- Full cloud backend for all modules
- Firebase Auth or OAuth-based authentication
- End-to-end encrypted health data storage
- Doctor and hospital integration
- FHIR/HL7 interoperability
- Better wearable brand support
- Advanced analytics dashboard for admins
- Multi-user family health account support
- Push notification backend
- Automated test suite and CI/CD
- PDF/image medical report comparison engine
- Prescription-to-medication auto-import

## 22. Conclusion
The All-in-One Health App is a comprehensive and ambitious healthcare software project that combines wellness tracking, medical record management, reminder systems, wearable integration, emergency support, insurance workflows, and AI-assisted interpretation into one unified platform. From a software engineering perspective, the project demonstrates modern Flutter architecture, modular organization, local persistence, backend extensibility, and applied AI integration.

For university submission, this project is strong because it addresses a real societal problem, applies multiple advanced technologies in one solution, and shows both technical breadth and practical user value. The codebase reflects a serious product-oriented build rather than a minimal academic prototype. Its biggest future improvement area is automated testing and stronger production-grade security, but the architectural foundation and feature scope are already substantial.

## 23. Suggested Report Chapters Based on This Documentation
You can directly build your university report using these chapters:

1. Introduction
2. Literature / Background
3. Problem Statement
4. Objectives
5. Scope
6. Proposed System
7. System Architecture
8. Modules Description
9. DFD and Workflow
10. Database Design
11. API Design
12. Agile Sprint Plan
13. Implementation Details
14. Testing and Validation
15. Results and Discussion
16. Limitations
17. Future Scope
18. Conclusion

## 24. Important Submission Note
This documentation is based on analysis of the current repository snapshot. Where sprint timing or some backend behaviors were not explicitly recorded in code, the documentation uses informed technical inference from the structure and implementation present in the project.
