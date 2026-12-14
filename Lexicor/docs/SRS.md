# Software Requirements Specification (SRS) — Lexicor

**Document Version:** 1.0  
**Status:** Draft for Approval  
**Architecture:** Flutter (Web, Android, iOS) + Supabase (PostgreSQL, Auth, Edge Functions)

---

## 1. System Overview & Architecture
Lexicor follows a layered client-backend architecture:
- **Presentation Layer (Flutter)**: Responsive UI switching between Desktop/Web (`≥ 1024px`, persistent sidebar) and Mobile (`< 1024px`, bottom navigation bar), styled with the *Executive Precision* dark design system (flat 1px borders, `#0066FF` primary accent, zero drop-shadows).
- **Domain & Data Layer (Dart)**: `SupabaseRepository` handles all CRUD, SM-2 scheduling, universal cross-language sync, and analytics queries. `AudioService` wraps `flutter_tts` for cross-platform speech synthesis.
- **Backend (Supabase)**:
  - **Auth**: Email/password + Anonymous Guest Sign-in.
  - **PostgreSQL Database**: Stores user profiles, language islands, sentences (with SM-2 metadata), and reader documents.
  - **Edge Functions**: Server-side translation proxy (`translate`) and media ingestion (`youtube_import`).

---

## 2. Supported Languages
All language codes are stored and queried in **lowercase ISO 639-1 format** and presented in **lexicographical order by language name**:

| Code | Language | TTS Locale |
|---|---|---|
| `ar` | Arabic | `ar-SA` |
| `zh` | Chinese | `zh-CN` |
| `fr` | French | `fr-FR` |
| `de` | German | `de-DE` |
| `id` | Indonesian | `id-ID` |
| `it` | Italian | `it-IT` |
| `ja` | Japanese | `ja-JP` |
| `pt` | Portuguese | `pt-PT` |
| `ru` | Russian | `ru-RU` |
| `es` | Spanish | `es-ES` |
| `th` | Thai | `th-TH` |

---

## 3. Functional Requirements

### FR-1: Authentication & User Provisioning
- **FR-1.1**: Users can sign in with email/password or enter Guest Mode (`signInAnonymously`).
- **FR-1.2**: On authentication, the system idempotently provisions a row in `public.users` using `upsert(..., onConflict: 'id', ignoreDuplicates: true)` to prevent race-condition `23505` errors.
- **FR-1.3**: Users can sign out from the sidebar or Settings, immediately returning to `LoginScreen`.

### FR-2: Universal Multi-Language Database & Auto-Sync
- **FR-2.1 (Unified Concept Sync)**: Each user has one default `language_islands` record per target language (matched case-insensitively on `target_language`).
- **FR-2.2 (Dynamic Sync on Switch)**: Whenever a user switches the active language in the header dropdown, the repository scans all `translated_text` (English concept) values across all of the user's islands, identifies concepts missing from the newly selected language's island, translates them into the target language, and inserts them automatically.
- **FR-2.3 (Auto-Heal)**: If any row in a non-English island has identical `original_text` and `translated_text`, sync automatically re-translates `translated_text` into the target language and repairs the row.
- **FR-2.4 (Unified Delete)**: Deleting a sentence removes all rows matching that English concept (`translated_text`) across all of the user's language islands so deleted items never resurrect on language switch.
- **FR-2.5 (Deduplication)**: Adding a sentence performs punctuation-agnostic, case-insensitive deduplication within the target island and returns a clear user-facing error on duplicates.

### FR-3: Smart Bidirectional Sentence Capture
- **FR-3.1**: The "Add Sentence" dialog exposes a **single input field** accepting either English or the active target language.
- **FR-3.2**: On save, the system calls the translation service to detect the source language:
  - If detected language matches the active target language → `original_text = input`, `translated_text = English translation`.
  - Otherwise (English input or proper-name misclassification) → `original_text = target-language translation`, `translated_text = English text`.
- **FR-3.3**: Multi-chunk translation responses are concatenated cleanly so multi-sentence inputs are never truncated.

### FR-4: Sentence Library & Manager
- **FR-4.1**: Displays all sentences for the active language with target text, English translation, topic, real SRS interval (`New` or `Xd`), real status (`Needs Review`, `Learning`, `Mastered`), and a clickable TTS speaker button.
- **FR-4.2**: Supports real-time text search (matching target or English text) and status filter chips (`All`, `Mastered`, `Learning`, `Needs Review`).
- **FR-4.3**: Selecting a row opens the Sentence Inspector (on web) displaying target/English text, TTS playback button, real SRS metrics (Interval, Ease Factor, Total Reviews, Retention %), **Edit Sentence**, and **Delete**. Raw database UUIDs must never be displayed in the UI.

### FR-5: Spaced Repetition Review (SM-2)
- **FR-5.1 (Queue)**: Loads all sentences in the active language where `next_review_date IS NULL` or `next_review_date < NOW()`, shuffled for active recall.
- **FR-5.2 (Flashcard Flow)**:
  - **Front**: Target language sentence + optional phonetics + TTS speaker button.
  - **Back (Flipped)**: English translation + SRS repetition/interval metadata.
- **FR-5.3 (Controls)**:
  - Web: Keyboard shortcuts (`Space` flip, `←` Struggled, `→` Mastered, `A` replay audio) **and** clickable buttons (`Reveal Translation`, `Struggled`, `Mastered`).
  - Mobile: Tap to flip, horizontal swipe left (Struggled) / right (Mastered).
- **FR-5.4 (SM-2 Calculation)**:
  - `Mastered` (`quality = 5`): `rep 0 → 1d`, `rep 1 → 6d`, `rep ≥ 2 → round(interval * ease)`; `repetitions++`.
  - `Struggled` (`quality = 2`): `repetitions = 0`, `interval = 1d`.
  - `ease_factor = max(1.3, ease + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)))`.
- **FR-5.5 (Streak & Daily Goal)**: Every logged review updates `cards_reviewed_today`, `last_study_date`, and increments/resets `streak_count` based on calendar day continuity.
- **FR-5.6 (Auto-Play)**: When enabled, advancing to a new card automatically speaks `targetText` in the active language.

### FR-6: Text-to-Speech (TTS) Audio
- **FR-6.1**: Clicking any speaker icon stops any active utterance, sets the TTS locale matching `currentLanguage.toLowerCase()`, and speaks `sentence.targetText`.

### FR-7: Dashboard, Settings & Profile
- **FR-7.1 (Dashboard)**: Displays live Streak, Due for Review, Mastered %, Total Vocabulary, Total Lifetime Reviews, Recovery Rate, and a 16-week Activity Heatmap bound to real review activity.
- **FR-7.2 (Header Progress)**: Displays the active language dropdown and real `Daily Target: X%` (`cards_reviewed_today / daily_goal`, clamped `0–100%`), refreshing on tab switches.
- **FR-7.3 (Settings)**: Placed before Profile in navigation; allows updating `daily_goal` (persisted to Supabase), previewing Pro upgrade tiers, and signing out.
- **FR-7.4 (Profile)**: Displays user avatar/initial, display name, email, active language, streak, daily goal progress, vocabulary count, lifetime reviews, and recovery rate.

### FR-8: Immersive Reader (Phase 2)
- **FR-8.1**: Users can submit a YouTube URL or article text, view a synced transcript, click unfamiliar words/phrases to translate, and save them directly to the Universal Library.

---

## 4. Database Schema (Supabase PostgreSQL)

```mermaid
erDiagram
    USERS ||--o{ LANGUAGE_ISLANDS : owns
    USERS ||--o{ DOCUMENTS : owns
    LANGUAGE_ISLANDS ||--o{ SENTENCES : contains

    USERS {
        uuid id PK
        varchar email
        varchar native_language
        varchar current_learning_language
        int streak_count
        int daily_goal
        int cards_reviewed_today
        timestamptz last_study_date
        timestamptz created_at
    }

    LANGUAGE_ISLANDS {
        uuid id PK
        uuid user_id FK
        varchar topic
        text description
        varchar target_language
        timestamptz created_at
    }

    SENTENCES {
        uuid id PK
        uuid island_id FK
        text original_text
        text translated_text
        varchar audio_url
        int repetitions
        int interval_days
        float ease_factor
        timestamptz next_review_date
        timestamptz created_at
    }

    DOCUMENTS {
        uuid id PK
        uuid user_id FK
        text title
        text original_content
        text translated_content
        varchar target_language
        varchar document_type
        timestamptz created_at
    }
```

### Schema Hygiene Notes (To Address in Logic Phase)
1. **Unused legacy table**: `srs_states` was created in the initial migration, while active SRS columns live directly on `sentences`. Decide whether to drop `srs_states` or migrate to it.
2. **Activity Heatmap history**: Currently only `cards_reviewed_today` and `last_study_date` are stored on `users`, so only today's cell on the 16-week heatmap has real data. Adding a `review_logs(id, user_id, sentence_id, reviewed_at, is_easy)` table will power full 16-week historical heatmaps and true accuracy stats.
3. **Explicit Permissions & RLS**: Any new table (e.g., `review_logs`) must include explicit `GRANT` statements and RLS policies scoped to `auth.uid() = user_id`.

---

## 5. Non-Functional Requirements
- **Performance**: Language switch sync must batch translations in parallel (`Future.wait`) and show a loading state while syncing.
- **Security**: All Supabase tables enforce RLS; no secret keys or service-role keys in client code (publishable/anon key only).
- **Reliability**: Zero unhandled exceptions on network/translation failures; graceful fallback messages in UI.
- **Maintainability**: Clean separation between UI screens, repository logic, and services; zero `dart analyze` errors and unit/widget test coverage for SM-2 and repository sync logic.

---

## 6. Recommended Execution Roadmap
1. **Step 1 — Sign off on BRD & SRS** *(Current Step)*: Review and finalize `docs/BRD.md` and `docs/SRS.md`.
2. **Step 2 — Features & Core Logic**: Clean up database schema (add `review_logs` for real 16-week heatmap, move translation behind Supabase Edge Function if desired, wire up CSV export & Reader ingestion, remove temporary scratch scripts).
3. **Step 3 — UI/UX Polish**: Eliminate remaining static mockups across Dashboard, Reader, Settings, and Mobile screens; refine responsive states & loading/error UX.
4. **Step 4 — Verification & Build**: Full `dart analyze`, automated tests, and production Web/Android/iOS builds.
