# Smart Crops (Agri Lynk) - Implementation Status & Feature Tracking Guide

This document tracks the user-accessible reality of every feature against `PROJECT_PLANNING.md`, `WEATHER_FEATURE_PLAN.md`, the PDF design specification, and `UI_UX_BLUEPRINT.md`.

**Audit date:** 2026-11-26 (Phase 1 MVP and locally closable Phase 2 gaps complete; Phase 3 partial; UI/UX craft line Field Almanac only; AI provider credits, universal-link domain, FCM delivery credentials, analytics dashboards, human privacy sign-off, and Cooperative Hub UI remain external)  
**Important:** A backend table, Edge Function, or test-only implementation is not a shipped feature. Statuses below describe what a farmer can actually use in the app today.

---

## 1. Summary Status Legend

- **[x] Implemented:** User-accessible end-to-end and integrated into the Flutter app.
- **[~] Partial:** UI or service exists, but the flow is incomplete, unwired, non-persistent, or placeholder-driven.
- **[B] Backend / schema only:** Migration, table, seed, or Edge Function exists with no app UI or service.
- **[T] Test-only:** Logic exists only in tests, not in production code.
- **[ ] Not implemented:** No user-accessible implementation.

---

## 2. Comprehensive Feature Tracking Table

| Module / Feature | Specification Reference | Status | Evidence and gap |
|---|---|---|---|
| Agri Lynk branding | Planning Sec 1, PDF Pages 1-3 | **[~] Partial** | Brand strings, onboarding, and tokenized identity via `AppTheme`; all screens (including auth) use tokens and ARB strings. Launcher icon (adaptive, API 26+ vector artwork + legacy rasters in all densities), branded launch splash (Canopy ground + Mist leaf + Palay seed), Android minSdk 24, release APK builds (`app-release.apk`, 55.6 MB). iOS remains raw-template and out of scope (Android-only decision). |
| Onboarding (3 pages) | Blueprint Sec 5.2 | **[x] Implemented** | `lib/features/onboarding/screens/onboarding_screen.dart` — 3 skippable pages, first-run routing via `onboarding_complete` flag and the route guard. Finishing onboarding updates `OnboardingController` so the guard re-evaluates immediately. |
| Email and password authentication | Planning Sec 3-4, PDF Page 4 | **[x] Implemented** | `lib/features/auth/screens/auth_screen.dart`, `SmartCropsService.signInWithEmail`, `signUpWithEmail`. Full-flavor auth (email/password, Google, Facebook, phone OTP), tokenized UI, localized strings, routed through go_router (`/auth`). |
| Google OAuth | Planning Sec 3-4, PDF Page 4 | **[x] Implemented** | `signInWithOAuth(OAuthProvider.google)`; platform configuration should be re-verified before release. |
| Facebook OAuth | Planning Sec 3-4, PDF Page 4 | **[x] Implemented** | `signInWithOAuth(OAuthProvider.facebook)`; platform configuration should be re-verified before release. |
| Phone number and SMS OTP | Planning Sec 3-4, PDF Page 4 | **[~] Partial** | OTP UI and service methods exist; success depends on a configured SMS provider. Phone-only users are supported by the latest migration. |
| Profile setup and multiple crop selection | Planning Sec 4, 7 (Page 5) | **[x] Implemented** | 3-step wizard in `lib/features/profile/screens/profile_setup_screen.dart` (About You → Main Crops → Permissions), preserving the existing `user_crops` relation; legacy `lib/screens/profile_setup_screen.dart` deleted. Permission tiles request camera/location/notifications through `permission_handler` (declared in `AndroidManifest.xml` and iOS `Info.plist`) with a settings fallback on denial. Completing setup updates `OnboardingController`, so the guard leaves `/setup/profile` immediately instead of bouncing back to it. |
| Dashboard Home / Field Briefing | Planning Sec 7 (Page 6), Blueprint Sec 5.6 | **[x] Implemented** | `lib/features/home/screens/home_screen.dart` is the routed Home: the priority action is chosen from live service data by `lib/features/home/domain/field_briefing.dart` (unit-tested); the weather panel reflects cached/live weather with a last-updated time; the Care Plan and Recent Diagnoses previews render real `calendarEvents`/`scanHistory` (with honest empty states), the advisory banner shows the latest unread notification only when one exists, and pull-to-refresh reloads data. Widget-tested and golden-tested. |
| Weather and location widget | Weather Plan Sec 2-5 | **[x] Implemented** | `weather_service.dart` with `wttr.in` (parses `precipMM`); weather is cached to SharedPreferences with a last-updated time shown on Home. Home briefing consumes the service for the critical-weather fact. |
| Notification bell and alerts modal | Planning Sec 6-7, PDF Page 6 | **[~] Partial** | `/advisories` is now a real inbox (`lib/features/advisories/screens/advisories_screen.dart`): lists `notifications`, unread badge, `advisoryMarkAllRead`, tap-to-mark-read. Realtime in-app delivery now exists (`SmartCropsService.startRealtimeNotifications()` subscribes to `notifications` inserts at startup, best-effort; requires the publication migration). No critical pin and no FCM/tap-to-deep-link yet. The legacy notification bell in the dashboard is removed (dashboard deleted). |
| Scan Crop capture UI | Planning Sec 5, 7 (Page 7) | **[~] Partial** | Full capture → review → result flow implemented in `lib/features/scan/screens/`: dark forest viewfinder with reticle, `scan_review_screen.dart` analyzes via `performAiScan`, `scan_result_screen.dart` renders severity/confidence/treatment steps. Captured images upload to the `scan-images` Supabase Storage bucket (authenticated, RLS-scoped), and offline captures enqueue and retry. The weekly quota (5 free scans) is enforced at the Analyze action: a free farmer out of scans is sent to `/pro`; counted client-side from `scan_history` (Mon–Sun) and `user_subscriptions` tier. |
| Scan result presentation | Blueprint Sec 5.11 | **[x] Implemented** | `lib/features/scan/domain/diagnosis_presenter.dart` maps raw diagnosis → severity band, confidence band (low <70%, medium 70–84%, high ≥85%), treatment steps; low confidence makes retake the primary action and hides partner offers. `ScanResultScreen` renders it and its Add to Field Calendar action enqueues a follow-up task via `lib/features/calendar/domain/task_draft.dart`. Widget-tested. Share now shares the diagnosis text via the system share sheet, and the result links to Agri Shop (`/shop?q=`) when partner offers are allowed. |
| AI analysis and multi-key rotation | Planning Sec 3, 5 | **[~] Partial** | `supabase/functions/scan-crop/index.ts` rotates through every under-quota active key (usage-ascending), supports BOTH providers (Gemini via `inline_data` base64 from a server-side image download; OpenAI via `image_url`), returns 502 with per-key error detail when no AI actually ran, and increments only the key that succeeded. `performAiScan` no longer inserts the fake 96.2% mock into scan_history; failures surface honestly as "Analysis failed". The function IS deployed; timeout raised 20s to 45s (Gemini under load is slow); verified reachable from the emulator (honest 502 path works; `gemini-2.5-flash` -> `gemini-3.8-flash`). Real diagnoses remain unverified: Google returned transient `503 UNAVAILABLE` ("high demand") on all Gemini keys and the OpenAI keys return `429` (no credits on the OpenAI account). The interactive path (not the offline queue) falls back to a clearly-labeled offline demo diagnosis (`lib/features/scan/domain/offline_demo_diagnosis.dart`, deterministic per (crop, image)) when the AI service cannot answer: the result is complete (curated Cause / Symptoms / Immediate care / Prevention / expert note for 22 diseases + healthy, `diagnosis_knowledge_base.dart`) and labeled Demo in-app (`_DemoNotice`) and in history (`source = demo_offline` column, migration `20261114000000_scan_history_source.sql`). Demo rows never consume the free weekly quota and are bucketed out of the paywall funnel by design; the UI result screen now shows complete disease detail for real AI results too. Requires pushing the `scan_history.source` migration. |
| My Crops management | Planning Sec 7, PDF Page 6 | **[x] Implemented** | `lib/features/crops/screens/crops_screen.dart` (routed at `/crops`) lists the farmer's Main Crops with optimal conditions and last-scan info; tapping a card opens `lib/features/crops/screens/crop_detail_screen.dart` (`/crops/:cropId`). Crop detail shows honest catalog growing conditions (`Not available` when missing — never invented), the latest two scans for that crop, upcoming tasks for that crop with an `Open calendar` link, and `Scan this crop` as the primary action; the crop scan button still jumps straight to capture. Widget-tested. Crop photos, growth-stage data, and a built-out care guide await schema fields. |
| Recommendations / Care Plan | Planning Sec 4, 7 | **[x] Implemented** | `lib/features/care_plan/screens/care_plan_screen.dart` (routed at `/care-plan`) — segments Today / This Week / Preventive built from the shared, unit-tested domain (`lib/features/calendar/domain/care_plan.dart`): weather-adjusted dates, reasons (overdue / weather / recent at-risk scan / routine), overdue and weather badges, tap-through to task detail, and honest suggestions from recent at-risk scans (`Recheck {crop} after {diagnosis}`) with one-tap add-to-calendar. Crop-stage personalization is not possible with the current schema (no stage field). Widget-tested. |
| Health Log | Blueprint Sec 5.12 | **[~] Partial** | `lib/features/health_log/screens/health_log_screen.dart` (routed at `/health-log`) shows a season summary (scans / healthy / at-risk) and the scan list with diagnosis severity derived from the presenter. Health Log master-detail now works at >=840px, and compact tap opens a scan detail sheet; widget-tested for selection, tap targets, labels, and 200% text scale. Filters and search remain unbuilt. |
| Scan History | Planning Sec 6-7 | **[x] Implemented** | Scan history is surfaced by `HealthLogScreen` (`/health-log`): season summary, severity from the diagnosis presenter, per-scan rows, and a scan detail pane/sheet. Legacy `history_screen.dart` deleted. Filters and search are not built. |
| Farmer profile and settings | Planning Sec 4 | **[~] Partial** | `lib/features/profile/screens/profile_screen.dart` (routed at `/profile`) supports inline profile editing, Main Crops display with Manage link, language switching via a `LocaleProvider` (app-wide, persisted), and sign out with confirmation. Grouped list gains an Agri Shop row alongside the Agri Pro row. No notification preferences or privacy management yet. |
| Main navigation | Blueprint Sec 4 | **[x] Implemented** | `lib/app/router/app_router.dart` — `go_router` `StatefulShellRoute.indexedStack` with 5 destinations (Home, Crops, Scan, Calendar, Profile), preserved branch state, responsive `NavigationBar` (<840px) / extended `NavigationRail` (≥840px), advisory/care-plan/health-log routes above the shell. Legacy `main_navigation_screen.dart` and `dashboard_screen.dart` removed. |
| Route guards and deep links | Blueprint Sec 4.3-4.4, ADR 0003 | **[~] Partial** | `lib/app/router/route_guard.dart` implements auth/onboarding/profile/role guards (unit-tested S2); wired into `buildAppRouter` redirect. The redirect reads live completion state from `OnboardingController` (seeded from SharedPreferences, refreshed on completion) instead of values captured at startup. Android/iOS `smartcrops://` schemes configured and `lib/app/deep_link_handler.dart` routes incoming links. Universal links (HTTPS domain) not configured; domain unconfirmed. |
| Supabase schema and RLS (core) | Planning Sec 6 | **[x] Implemented** | Core tables and policies exist in `supabase/migrations/20260311000000_smart_crops_schema.sql`. |
| Push notifications (FCM / Realtime) | Planning Sec 4 (Phase 2) | **[~] Partial** | Supabase Realtime is wired: `SmartCropsService.startRealtimeNotifications()` (called at startup) subscribes to `notifications` inserts for the signed-in user and surfaces them live in the advisory banner and inbox. The publication migration `supabase/migrations/20261113010000_enable_realtime_notifications.sql` was pushed by the user. FCM is wired for Android: `com.google.gms.google-services` plugin + `firebase_messaging`, `lib/app/push/push_notifications.dart` requests permission, uploads the token to the new `device_tokens` table (RLS; self-upload/delete only; migration `supabase/migrations/20261113020000_device_tokens.sql`), refreshes on `onTokenRefresh`, and routes taps (`routeForNotificationData`, unit-tested) to safe existing routes (`/calendar/events/:id`, `/crops/:cropId`, `/health-log`, `/advisories`). Signing out deletes the device token. Android scope decided (Android-only). The campaign send-campaign payload/authz seam is pure and Deno-tested (`supabase/functions/send-campaign/payload.test.ts`); real delivery still needs a Firebase service account secret, the Edge Function wrapper, and deployment (Console-sent test notification reached the device on 2026-11-14). |
| Personalized Crop Calendar | Core differentiation strategy | **[~] Partial** | `lib/features/calendar/screens/field_calendar_screen.dart` (routed at `/calendar`) renders real `crop_calendar_events` with Today/Week/Month filters, completion toggle, overdue and weather-adjusted badges, calls `adjustForWeather` with the live precipitation forecast, and now has a task detail screen (`/calendar/events/:eventId`, `lib/features/calendar/screens/task_detail_screen.dart`: why-now reason, weather note, related scan link, edit/delete) and an add-task sheet (`lib/features/calendar/widgets/task_form_sheet.dart`). Both persist through the new `SmartCropsService.addCalendarEvent` / `updateCalendarEvent` / `deleteCalendarEvent` methods; `/scan/result` now creates a follow-up task (`TaskDraft.followUpForScan`, severity-based 3/7/14-day timing) from its Add to Field Calendar action. Default events are still generated imperatively in `farm_data_loader.dart` (generic, not crop-specific); recurrence and reminder fields are not in the schema. |
| Offline caching and sync queue | Planning Sec 4 (Phase 2), Weather Plan Sec 5 | **[x] Implemented** | `lib/features/scan/domain/scan_queue.dart` (enqueue → upload → analyze → complete with 3-attempt exponential backoff, manual retry, delete; unit-tested S6) is wired into the capture flow via `ScanQueueProvider` + `SharedPreferencesScanQueueStore`. Farm data is cached: `ServiceDataCacheStore` persists crops/calendar/advisories/scans and `SmartCropsService.initializeUserData` falls back to the snapshot on a failed refresh (unit-tested), so screens show last-known data offline instead of an error. Weather is cached separately (`WeatherCacheStore`). |
| Localized language support (EN/TL/CEB) | Planning Sec 4 (Phase 2), Blueprint Sec 9 | **[x] Implemented** | `gen-l10n` output (`lib/l10n/app_{en,tl,ceb}.arb` + generated `app_localizations*.dart`) is wired into `MaterialApp.router` with `SharedPreferences` persistence and device-locale fallback (`lib/app/localization/language_preference.dart`). Language is switchable from Profile; all routed screens, including auth, use ARB strings. |
| Design system and tokens | Blueprint Sec 3, ADR 0005 | **[x] Implemented** | `lib/app/theme/` implements `AppTheme.light()`; tokens parity and WCAG AA contrast are unit-tested. All routed screens consume tokens and ARB strings. Fraunces + Public Sans are bundled under `assets/fonts/` with OFL licenses. |
| Responsive / adaptive layouts | Blueprint Sec 6, ADR 0004 | **[~] Partial** | The navigation shell adapts (bottom bar to NavigationRail at >=840px) and every top-level screen body is constrained to 1120px on wide windows. Crops and Health Log are master-detail at >=840px (list left, detail right; phone flow preserved). Agri Shop grid adapts 1/2/3 columns. Home and Calendar keep single-column shells; deeper per-screen adaptation is incremental. |
| Deep links (advisory → record) | Blueprint Sec 4.4-4.5, ADR 0003 | **[~] Partial** | `lib/app/router/advisory_link_resolver.dart` maps advisory targets (scan, task, crop, advisory, cooperative) to destinations; missing `recordId` falls back to `/advisories` (unit-tested S9). Push delivery is not implemented. |
| Marketplace / Agri Shop | Planning Sec 4 (Phase 2), 8, Blueprint Sec 5.16 | **[~] Partial** | `lib/features/shop/` ships the routed Shop: search-and-rank catalog (`filterAndSortProducts`, disease-then-name relevance, then price), category filter chips, adaptive grid (1/2/3 columns), honest empty and error states, partner disclosure sheet before any outbound link, a product detail screen (`/shop/products/:productId`) and a Profile row. Entry from the scan result when partner offers are allowed (`/shop?q=<diagnosis>`). Reads the seeded `merchant_products` (public RLS read) via `SmartCropsService.fetchMerchantProducts`. Partner offers carry the honest disclosure and safety copy. Remaining: real partner data beyond the 4 seeded rows, and image URLs. |
| Agri Pro subscription and quota | Planning Sec 4 (Phase 3), 8 | **[~] Partial** | `user_subscriptions` table exists (RLS; read via `lib/features/pro/services/agri_pro_entitlement.dart`). The weekly quota (5 free scans, Mon reset) is enforced at Analyze and backed by the `/pro` paywall (`lib/features/pro/screens/agri_pro_paywall_screen.dart`; honest "not configured yet" billing via the `BillingRepository` seam) plus `/pro/manage` (`lib/features/pro/screens/agri_pro_manage_screen.dart`, restore + cancel instructions) and a Profile Agri Pro row. Prices approved: ₱99/month, ₱499/6 months. Real purchases remain out of scope; SimulatedProBilling is kept for the tester build (no Play Store release planned). |
| Cooperative / enterprise dashboard | Planning Sec 4 (Phase 3), 8 | **[B] Backend only** | `cooperative_admins`, `cooperative_members`, and `broadcast_advisories` tables exist in `20260314000000_cooperative_enterprise.sql`. Outbreak and broadcast logic is test-only in `cooperative_test.dart`. No UI or service. |
| Scan quota policy | Blueprint Sec 5.17 | **[x] Implemented** | `lib/features/scan/domain/scan_quota.dart` — pure `evaluateScanQuota`: 5 free scans/week resetting Monday 00:00 local, queued scan reservation, Agri Pro unlimited; unit-tested. This week's usage is counted from `scan_history` (`lib/features/scan/domain/weekly_scan_window.dart`) and the quota is enforced at the Analyze action in `scan_review_screen.dart`; the paywall carries the honest quota context and plan terms. |
| Sync queue / offline scan | Blueprint Sec 8, ADR 0007 | **[x] Implemented** | `lib/features/scan/domain/scan_queue.dart` — enqueue, concurrent-safe processing, exponential backoff (30s/2m/10m), manual retry, explicit delete; unit-tested. Wired into the capture flow via `ScanQueueProvider` + `SharedPreferencesScanQueueStore`; offline captures enqueue and retry automatically. |
| Analytics and measurement | Blueprint Sec 10, ADR 0009 | **[~] Partial** | `lib/app/analytics/` implements the privacy-safe wrapper (`Analytics` envelope: language/tier/source_screen/app_version; PII-shaped keys stripped before any sink). A `GoRouter` `AnalyticsRouteObserver` emits `*_viewed` events for 10 top-level routes; canonical manual instrumentation covers home priority action, scan funnel (photo/gallery/permissions/analyze/result/add-to-calendar), care plan, calendar, advisories, profile, onboarding wizard, and the paywall. `SupabaseAnalyticsSink` is enabled (`kRemoteAnalyticsEnabled = true`; migration `20261113000000_analytics_events.sql` pushed); events persist to `analytics_events`. Event taxonomy is now contract-checked against the blueprint (`test/app/analytics/analytics_taxonomy_test.dart`) and policy is documented in `PROJECT_KNOWLEDGE/DOCUMENTS/ANALYTICS_PRIVACY_REVIEW.md`. Remaining: auth/OTP and cooperative events (screens do not exist), dashboards themselves, and human privacy sign-off. |
| Accessibility (WCAG 2.2 AA) | Blueprint Sec 7 | **[~] Partial** | Automated coverage at the confirmed widget seams (Home, Scan Result, Health Log): 200% text-scale overflow tests (`test/app/accessibility_text_scale_test.dart`, `test/features/health_log/health_log_screen_test.dart`), Android/iOS tap-target and labeled-tap-target guideline checks (`test/app/accessibility_guidelines_test.dart`, Health Log test). Not yet a manual TalkBack/VoiceOver pass or a full-semantics audit of every screen. |

---

## 3. Phase 1 progress notes

Phase 2 slice 1 — **personalized calendar & care** — is also implemented: the Care Plan segments Today / This Week / Preventive from a shared, unit-tested domain (`lib/features/calendar/domain/care_plan.dart`) with reason chips (overdue / weather / recent at-risk scan / routine), honest suggestions from at-risk scans with add-to-calendar, a task detail screen at `/calendar/events/:eventId` with why-now/weather/related-scan info and edit/delete, an add-task sheet, and `/scan/result`'s Add to Field Calendar action creating a follow-up task. All new strings are EN/TL/CEB via ARB. Incidental fix: `DeepLinkHandler.start()` no longer crashes the app/tests on platforms without the `app_links` plugin (e.g., Windows and widget tests).

Phase 2 slice 2 — **Agri Pro quota + paywall (prices approved)** — is implemented: a free farmer out of weekly scans (5/Mon-reset, counted from `scan_history`, queued reservations honored) is sent from Analyze to `/pro`; the paywall renders the Free plan summary, Pro features, Monthly ₱99 / Seasonal ₱499 (16% saved, pre-selected), transparent renew and cancel-anytime terms, and the quota context when entered at the weekly quota; `/pro/manage` shows plan, renewal, billing channel and cancel/restore instructions; a Profile row links to the paywall or manage screen. Entitlement is read from `user_subscriptions` via `AgriProEntitlement`; billing ships honestly unconfigured (`BillingRepository` seam) until Play Console/App Store Connect products are live, and the tester build uses `SimulatedProBilling` — no money changes hands, while the purchase path writes the same `user_subscriptions` row a real purchase would so the tester account behaves as if it were Pro (reinstalls included).

Phase 2 slice 6 — **AI provider rotation + honest failure** — is implemented: the edge function now rotates across all under-quota keys, speaks Gemini (`inline_data`) and OpenAI (`image_url`), and returns 502 with per-key detail instead of a canned diagnosis; the client no longer fabricates a 96.2% mock into scan_history. Requires redeploying the function and rebuilding the app.

Phase 2 slice 5 — **FCM Android plumbing** — is implemented: `google-services.json` (package `com.agrilynk.smartcrops`) is wired via the google-services Gradle plugin and `firebase_messaging`; device tokens upload to `device_tokens` and delete on sign-out; taps route via `routeForNotificationData` to safe existing routes. Also renamed the display name to "Smart Crops" (Android label, iOS/macOS bundle names, web/desktop titles) and normalized applicationId/bundle ID to `com.agrilynk.smartcrops` across platforms.

Phase 2 slice 4 — **Agri Shop + adaptive + realtime** — is implemented: `/shop` and `/shop/products/:productId` render the seeded partner catalog with search/rank, category chips, honest empty/error states, a partner-disclosure confirmation before any outbound merchant link, analytics (`shop_viewed`, `shop_search`, `shop_filter_changed`, `shop_product_viewed`, `partner_disclosure_viewed`, `partner_link_opened`), and a pre-filtered entry from the scan result (`/shop?q=<diagnosis>`, only when partner offers are allowed); Crops is master-detail at >=840px via the extracted `CropDetailContent`; all top-level screen bodies cap at 1120px; Supabase Realtime surfaces new advisories live; the share action now shares the diagnosis text. Requires pushing `supabase/migrations/20261113010000_enable_realtime_notifications.sql`. FCM background push still needs a Firebase project.

Phase 2 slice 3 — **analytics instrumentation** — is implemented: `lib/app/analytics/analytics.dart` (`Analytics`, `SupabaseAnalyticsSink`, `DebugAnalyticsSink`, PII-stripped envelope), a GoRouter `AnalyticsRouteObserver` for page-view events, a tap-safe `AnalyticsContext.trackEvent` helper that always no-ops when the provider is absent, and canonical-taxonomy events at the home/scan/care-plan/calendar/advisories/profile/paywall/wizard touch points. `user_id` is deliberately not sent; events now persist to `analytics_events` (flag flipped 2026-11-14 after the migration was pushed).

The following Phase 1 items are now user-accessible or implemented in production code:

- **Navigation shell** replaces the old two-tab `MainNavigationScreen` (deleted); `/home`, `/crops`, `/scan`, `/calendar`, `/profile`, `/advisories`, `/care-plan`, `/health-log`, `/onboarding`, `/setup/profile`, and `/auth` are routed.
- **Onboarding** (3 skippable pages) and **profile setup wizard** (About You → Main Crops → Permissions) are implemented and routed.
- **Home Field Briefing** computes the priority action from live service data (critical weather, overdue tasks, recent at-risk diagnoses, routine care) using the tested domain logic in `lib/features/home/domain/field_briefing.dart`. The Care Plan and Recent Diagnoses previews render real service data (no hardcoded seeds), the advisory banner only appears for a real unread notification, and pull-to-refresh reloads data.
- **Scan capture → review → result** is implemented with a designed capture viewfinder, local image preview, Supabase Storage upload to the `scan-images` bucket (when authenticated, with RLS), an offline queue (`ScanQueueProvider` + `SharedPreferencesScanQueueStore`) that enqueues on network failure or missing connectivity and retries on restore, and a diagnosis presenter (`lib/features/scan/domain/diagnosis_presenter.dart`) that drives severity, confidence, and treatment steps.
- **Advisories** is a real inbox at `/advisories` listing `notifications`, with unread badge and mark-all-read. **Crops**, **Field Calendar**, **Health Log**, **Care Plan**, and **Profile** are all wired to real service data: weather-adjusted tasks (live `precipMM` from wttr.in), season summary with diagnosis severity, care items from pending calendar tasks, editable profile, persisted language switching via `LocaleProvider`.
- **Route guards** enforce auth, onboarding, profile completion, and cooperative role access; **deep links** (`smartcrops://…`) open the matching record via `lib/app/deep_link_handler.dart`; the authentication session is checked client-side only.
- **Localization** (EN/TL/CEB) is wired into the app shell via `gen-l10n` output and `AppLocalizations`; Profile switches locale app-wide; auth uses ARB strings.
- **Fonts** (Fraunces display, Public Sans body) are bundled under `assets/fonts/` with OFL licenses.
- **Offline**: weather is persisted to SharedPreferences (`WeatherCacheStore`) with a last-updated time shown on Home; scan images persist via the offline queue. The Home weather panel reflects the cached value when the network is down.
- **Cached surfaces:** farm data (crops, calendar, advisories, scan history) is persisted via `ServiceDataCacheStore` (`lib/services/service_data_cache_store.dart`, JSON snapshot of `FarmSnapshot`). `SmartCropsService.initializeUserData` (`lib/services/smart_crops_service.dart`) falls back to the cached snapshot on a failed refresh and exposes `lastUpdated`; a successful refresh overwrites the cache. Unit-tested at the service seam (`test/services/smart_crops_service_cache_test.dart`).
- **Crop detail** (`/crops/:cropId`, `lib/features/crops/screens/crop_detail_screen.dart`) opens from a Crops card tap and shows the crop name, honest catalog growing conditions (with `Not available` when absent), the latest two scans for that crop, and upcoming tasks for that crop with an `Open calendar` link; `Scan this crop` is the primary action. Widget-tested (`test/features/crops/crop_detail_screen_test.dart`).
- All legacy screens in `lib/screens/` were migrated to `lib/features/` and deleted; no hardcoded-UI screens remain.
- **Global states:** every routed data screen shows a shared `LoadingState` while the service initializes and an `ErrorState` with retry on failure (`SmartCropsService.errorMessage`, `lib/app/widgets/feedback_states.dart`). Cold start now preloads `initializeUserData` before the first frame.

Android release hardening done 2026-11-14: Android-only scope confirmed; brand adaptive launcher icon + branded splash; minSdk 24; release build green (`flutter build apk --release`, debug-fallback signing until a release keystore is added via `key.properties` - the gradle build reads it automatically); release signing config wired and `key.properties`/`*.jks` git-ignored.

Demo-resilience sprint (2026-11-14): offline demo diagnosis fallback so scans always complete - deterministic sample result from a curated PH crop/disease bank (Rice/Corn/Tomato/Eggplant/Mango/Pechay/Banana/Coconut) with full detail sections (cause, symptoms, immediate care, prevention, when to call an expert) rendered for both AI and demo results. Demo rows tag `source=demo_offline`, skip quota, and carry an in-app "Demo diagnosis" banner; absence of AI quota/credits no longer blocks a complete walkthrough.

Still not done: universal links (HTTPS domain), real AI provider validation, FCM campaign delivery, analytics dashboards and human privacy sign-off, a manual TalkBack/VoiceOver pass and full-semantics audit, and deeper master-detail layouts beyond Crops and Health Log.

Test coverage added for build-order item 14: router (`test/app/router/app_router_test.dart`), localization (`test/l10n/*`, `test/localization_test.dart`), widget seams (Home Field Briefing in `test/features/home/home_screen_test.dart`, Scan Result low-confidence in `test/features/scan/scan_result_screen_test.dart`), accessibility guidelines, and golden snapshots at the two confirmed widget seams (`test/app/golden_test.dart`, baselines under `test/app/goldens/`). Golden tests load the bundled Fraunces/Public Sans fonts and the SDK Material Icons font so renders are faithful; regenerate with `flutter test --update-goldens`.

These gaps are planned in `UI_UX_BLUEPRINT.md`: Phase 1 (global states, cached surfaces), Phase 2 (Agri Pro, Agri Shop, push, analytics, adaptive polish), Phase 3 (Cooperative Hub).

---

## 4. Maintenance and update guidelines

1. **Status reflects the farmer's experience.** Do not mark a feature `[x]` because a table, function, or test exists.
2. **Cite evidence.** Link the screen, service, migration, or test that proves the status.
3. **Update with the blueprint.** If a feature's UX changes, update `UI_UX_BLUEPRINT.md` and the relevant ADR in the same change.
4. **Keep the legend honest.** Use `[B]` and `[T]` for backend-only and test-only work instead of stretching `[~]`.
5. **Reference this document in pull requests** when a roadmap item moves between statuses.

---

## 5. UI/UX craft upgrade (2026-11-22)

Executed TDD-first from `design/prototypes/` (14 pages × 3 structurally different variants, real EN copy and token CSS, `?variant=` switcher). See ADRs 0010–0012 for the direction, overlay and motion decisions.

| Slice | Status | Evidence |
|---|---|---|
| Field Almanac evolution (no rebrand) | **[x]** | ADR 0010; tokens/blueprint/copy unchanged, craft added |
| Per-page prototypes + briefs | **[x]** | `design/prototypes/index.html` and `design/prototypes/<page>/` |
| Motion tokens in Dart | **[x]** | `AppMotion` in `lib/app/theme/app_tokens.dart`; parity test in `test/app/theme/tokens_test.dart` |
| Shared overlay hero + section header | **[x]** | `lib/app/widgets/overlay_hero.dart`, `section_header.dart`; used on Home, Onboarding, Agri Pro |
| Service-role key removed from app bundle | **[x]** | `test/app/config/secret_bundling_test.dart`; key moved to ignored `supabase/.env.local` |
| Edge function JWT ↔ `userId` binding + locked CORS | **[x]** | `supabase/functions/scan-crop/auth.ts`, `auth.test.ts` (8 Deno tests); client sends bearer token |
| Demo diagnoses excluded from Health Log stats and labeled in the list | **[x]** | `features/health_log/domain/health_log_statistics.dart` + test |
| Sample weather cannot claim critical weather or reschedule tasks | **[x]** | `WeatherCondition.isSample`, `isCriticalWeather`, `WeatherForecast.isSample` + tests |
| One Storage upload per queued scan | **[x]** | `test/features/scan/scan_queue_upload_test.dart` |
| Dead advisory deep links retargeted to registered routes | **[x]** | `advisory_link_resolver.dart` + test |
| Client self-granted Agri Pro closed | **[x]** | `supabase/migrations/20261122000000_close_self_granted_premium.sql`, `set-pro-tester` Edge Function, `billing_boundary_test.dart` |
| Cross-user cache leak closed | **[x]** | user-scoped cache keys + `clear()` on sign-out, `smart_crops_service_cache_test.dart` |
| Generated photography overlays | **[x]** | Six images generated in OpenAI/Gemini free tier, optimized to WebP (814 KB total), wired into `OverlayHero` and three detail surfaces; credits in `PROJECT_KNOWLEDGE/ASSETS.md`, originals in `design/overlays/originals/` |
| Scrim strengthening | **[x]** | Added `AppColors.imageScrim` (rgba(18,55,42,0.82)) token; created `ScrimmedImage` widget; applied to Crop detail, Product detail, and Scan capture — replaced saturated darken filter with real overlay; switched icons to `textInverse` for WCAG AA (was 2.02:1); bumped Scan placeholder alpha 0.35→0.6; new test `scrimmed_image_test.dart` |
| HyperFrames ambient video loop | **[ ]** | Deferred per ADR 0012; `ffmpeg` not installed |

Verification at the craft-sprint checkpoint: `flutter test` (213 passing), `flutter analyze` (only pre-existing info-level lints), `deno test` edge-function seam (8 passing), `deno check` both edge functions. Home golden baseline regenerated for the intended visual change.

---

## 6. Glass layer retired (2026-11-26)

ADR 0013 is superseded; ADR 0001's opaque-surface rule is restored; `GLOSSARY.md` keeps Scrim only. Tokens are back to `v1.0.0`.

| Slice | Status | Evidence |
|---|---|---|
| Glass tokens removed | **[x]** | `design/tokens.json` has no `glass` family; `AppGlass` removed from `app_tokens.dart` |
| Live blur removed | **[x]** | `GlassSurface` and `test/app/widgets/glass_surface_test.dart` deleted; no `BackdropFilter` in `lib/` |
| Heroes and navigation opaque | **[x]** | `OverlayHero` and `_ResponsiveBottomNavigation` use the Forest scrim/gradient without a glass plate |
| Prototype glass removed | **[x]** | glass variables and `.glass-dark` deleted from `design/prototypes/shared/tokens.css`; all 14 briefs and 5 pages have no glass |
| Motion/AI/backend gates | **[x]** | unchanged and re-verified (`flutter-motion` rules, overlay fallback, Supabase migrations/functions) |

Verification after the revert: `flutter test` (see final checkpoint below); `flutter analyze` (info-level lints only); `deno test` (23 passing).

Not changed: backend, business logic, localization, fonts or IA; HyperFrames video and dark mode remain deferred.

Generated overlays landed after this section: six WebP assets in `assets/images/overlays/`, wired into Home, Onboarding, Agri Pro, Scan capture, Crop detail and Product detail. Originals and credits are in `design/overlays/originals/` and `PROJECT_KNOWLEDGE/ASSETS.md`.

ADR 0014 records the supplied CropCare material (`PROJECT_KNOWLEDGE/DOCUMENTS/REFERENCE.md`, `PROJECT_KNOWLEDGE/IMAGES/REFERENCE/HOME_REFERENCE.png`) as secondary visual guidance only. The Field Almanac line remains the only design line.

---

## 7. CropCare line retired (2026-11-26)

The separate CropCare design line was removed so the app has a single design source, `design/prototypes/`.

| Slice | Status | Evidence |
|---|---|---|
| CropCare prototypes removed | **[x]** | `design/prototypes-cropcare/` deleted |
| CropCare Flutter surface removed | **[x]** | `lib/cropcare/` and `/cropcare/*` routes deleted |
| CropCare contracts removed | **[x]** | `test/cropcare/`, `test/design/cropcare_prototype_contract_test.dart` deleted |
| Field Almanac remains the only design line | **[x]** | `design/prototypes/`, `design/prototypes/IMPLEMENTATION_MAP.md` |

Current verification: flutter test (683 passing); flutter analyze (info-level lints, no errors); deno test (60 passing across scan-crop and send-campaign seams).

Advisories "mark all read" now issues one bulk update and one UI refresh; the previous per-notification reload re-fetched the whole farm dataset for every unread item.

## On-device scan model (2026-11-29)

`SCAN_ENGINE=local_ml` runs the bundled trained leaf classifier instead of calling the `scan-crop` edge function; the API path remains the default and is also the fallback on web, where TFLite is unavailable. The shippable model is now `assets/models/crop_classifier_v1.tflite` (12 classes: rice, corn, tomato; pechay pending images), dynamic-range INT8 weights, with 97–100% accuracy on source-held-out rice images and a passing on-device scan smoke test at 60%/15% thresholds. The 11-class bootstrap model is retained only as an integration artifact. `ml/` holds the manifest, taxonomy generator, fetch and train scripts, plus internal and external evaluation reports. Low-confidence or out-of-mask results become Inconclusive Scans: recorded in Health Log, excluded from statistics, with no notification and no confidence figure.

---

## 8. Phase 2 gap closure (2026-11-22)

These were the locally closable Phase 2 gaps; each was done red→green with TDD.

| Gap | Status | Evidence |
|---|---|---|
| Health Log adaptive/accessibility | **[x]** | Health Log master-detail at >=840px, compact scan-detail sheet, tap-target/label and 200% text-scale widget tests in `test/features/health_log/health_log_screen_test.dart` |
| Analytics taxonomy/retention | **[x]** | `test/app/analytics/analytics_taxonomy_test.dart`, `ANALYTICS_PRIVACY_REVIEW.md`, and four canonical event-name corrections |
| FCM send-campaign pure seam | **[x]** | `supabase/functions/send-campaign/payload.test.ts` (payload validation, safe paths, 500-token batching, cooperative role authz) |

Externally blocked, so not claimed as closed:

- Real AI diagnosis validation needs working Gemini or OpenAI quota/credits.
- Universal links need an owned HTTPS domain and hosted association files.
- FCM campaign delivery needs a Firebase service-account secret, the Edge Function wrapper, and deployment.
- Analytics dashboards need a destination and owner; ADR 0009 human privacy sign-off is still required.
- Manual TalkBack/VoiceOver and full-semantics audit need a device pass.

---

## 9. Prototype verdict fold-in (2026-11-22)

Systematic debugging found that five chosen verdict elements had no acceptance contract, so they drifted into "deferred polish". All 14 briefs now map to Flutter code in `design/prototypes/IMPLEMENTATION_MAP.md`, guarded by `test/design/prototype_verdict_coverage_test.dart`.

| Element | Status | Evidence |
|---|---|---|
| P3 wide trust panel | **[x]** | `lib/features/auth/screens/auth_screen.dart` — `LayoutBuilder` places one `OverlayHero` trust panel beside the opaque phone-first form at ≥840px |
| P5 wide split dashboard | **[x]** | `lib/features/home/screens/home_screen.dart` — `LayoutBuilder` splits briefing/priority left and care/recent scans right at ≥840px |
| P10 critical banner | **[x]** | `lib/features/advisories/screens/advisories_screen.dart` — severity-driven opaque banner above the inbox; `AppNotification.severity` parses an optional backend field |
| P13 comparison table | **[x]** | `lib/features/pro/screens/agri_pro_paywall_screen.dart` — Free / Monthly / Seasonal comparison table on the plan screen |
| P14 two-column profile | **[x]** | `lib/features/profile/screens/profile_screen.dart` — grouped farm and settings columns at ≥840px |

No visual world changed: this completes the Field Almanac direction under ADR 0010. New l10n keys are present in EN/TL/CEB. The critical banner is client-ready but needs a `notifications.severity` column from the backend; the Supabase CLI was unavailable, so that schema migration was not generated in this change.

---

## 10. Premium redesign and screen specs (2026-11-28)

The HTML prototypes in `design/prototypes/` were deleted (ADR 0016); the implementation map above is kept as history. Flutter is the only visual source of truth, and each redesigned screen gets a spec in `design/screens/`, guarded by `test/design/screen_spec_contract_test.dart`. The premium redesign runs one screen per pull request inside Field Almanac (ADR 0017), starting with auth.

| Item | Status | Evidence |
|---|---|---|
| Prototypes retired | **[x]** | `design/prototypes/` and `prototype_verdict_coverage_test.dart` deleted |
| Product context | **[x]** | `PRODUCT.md` |
| Auth redesign | **[x]** | `design/screens/03-auth.md`, `lib/features/auth/` |
| Onboarding redesign | **[x]** | `design/screens/02-onboarding.md`, `lib/features/onboarding/`; shared `PillButton` and `ReticleFrame` in `lib/app/widgets/` |
| Home redesign | **[x]** | `design/screens/05-home.md`, `lib/features/home/screens/home_screen.dart`; golden pinned to a fixed clock |
| Scan capture redesign | **[x]** | `design/screens/06-scan.md`, `lib/features/scan/screens/scan_capture_screen.dart`|
| Crops redesign | **[x]** | `design/screens/07-crops.md`, `lib/features/crops/screens/crops_screen.dart` |
| Calendar redesign | **[x]** | `design/screens/08-calendar.md`, `lib/features/calendar/screens/field_calendar_screen.dart` |
| Profile redesign | **[x]** | `design/screens/09-profile.md`, `lib/features/profile/screens/profile_screen.dart` |
| Shop redesign | **[x]** | `design/screens/10-shop.md`, `lib/features/shop/screens/shop_screen.dart` |
| Health Log redesign | **[x]** | `design/screens/11-health-log.md`, `lib/features/health_log/screens/health_log_screen.dart` |
| Care Plan redesign | **[x]** | `design/screens/12-care-plan.md`, `lib/features/care_plan/screens/care_plan_screen.dart` |
| Advisories redesign | **[x]** | `design/screens/13-advisories.md`, `lib/features/advisories/screens/advisories_screen.dart` |
| Crop detail redesign | **[x]** | `design/screens/14-crop-detail.md`, `lib/features/crops/screens/crop_detail_screen.dart` |
| Task detail redesign | **[x]** | `design/screens/15-task-detail.md`, `lib/features/calendar/screens/task_detail_screen.dart` |
| Product detail redesign | **[x]** | `design/screens/16-product-detail.md`, `lib/features/shop/screens/product_detail_screen.dart` |
| Agri Pro paywall redesign | **[x]** | `design/screens/17-agri-pro-paywall.md`, `lib/features/pro/screens/agri_pro_paywall_screen.dart` |
| Agri Pro manage redesign | **[x]** | `design/screens/18-agri-pro-manage.md`, `lib/features/pro/screens/agri_pro_manage_screen.dart` |
| Profile setup redesign | **[x]** | `design/screens/19-profile-setup.md`, `lib/features/profile/screens/profile_setup_screen.dart` |
| Bottom navigation redesign | **[x]** | `design/screens/20-bottom-navigation.md`, `lib/app/widgets/app_bottom_bar.dart` |
| Location picker (new, Davao del Sur) | **[x]** | `design/screens/22-location-picker.md`, `lib/features/profile/widgets/location_picker_sheet.dart`, `assets/data/davao_del_sur_locations.json` |
| Manage crops (new page) | **[x]** | `design/screens/21-manage-crops.md`, `lib/features/profile/screens/manage_crops_screen.dart` |
| Scan review and result redesign | **[x]** | `design/screens/06a-scan-review.md`, `design/screens/06b-scan-result.md`; `/scan/review` and `/scan/result` are go_router routes above the shell |
| Crops, calendar, remaining screens | **[ ]** | one pull request each |
