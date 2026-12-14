# Business Requirements Document (BRD) — Lexicor

**Document Version:** 1.0  
**Status:** Draft for Approval  
**Project:** Lexicor — Multi-Language Acquisition & Active Recall Platform  
**Platforms:** Web, Android, iOS (Flutter + Supabase)

---

## 1. Executive Summary
**Lexicor** is a cross-platform language acquisition SaaS application designed for learners who want to capture, organize, and master real-world vocabulary and sentences across multiple languages without duplicating effort. Instead of maintaining isolated flashcard decks per language, Lexicor treats a learner's saved phrases as a **Universal Phrasebook**—automatically translating and syncing saved concepts across any selected target language while tracking spaced-repetition mastery per language.

---

## 2. Business Objectives
1. **Frictionless Vocabulary Capture**: Enable users to save a word or sentence in *either* English or their active target language with automatic bidirectional translation and pronunciation.
2. **Cross-Language Reusability**: Allow learners studying multiple languages to switch languages seamlessly and immediately study their entire saved concept library in the newly selected language.
3. **Measurable Retention & Habit Formation**: Drive daily engagement through Spaced Repetition (SM-2 / FSRS), configurable daily study goals, streaks, and visual progress analytics.
4. **Freemium SaaS Monetization**: Offer a compelling free core experience (manual capture, universal library, SM-2 review, TTS) while converting power users to **Lexicor Pro** for AI-powered media ingestion, unlimited storage/languages, and advanced analytics.

---

## 3. Target Audience & User Personas
- **Primary Persona — Busy Professional / Polyglot Learner**: Learns 1–3 languages for career or travel; needs fast capture, zero manual translation friction, keyboard-driven web review, and mobile on-the-go practice.
- **Secondary Persona — Immersion Learner**: Consumes foreign-language videos and articles and wants to extract unfamiliar words/sentences directly into an active recall queue.

---

## 4. Business Model & Pricing Tiers (Freemium SaaS)

| Capability | Free Tier | Lexicor Pro (Paid) |
|---|---|---|
| Account & Cloud Sync (Web + Mobile) | Included | Included |
| Universal Phrasebook & Auto-Translation | Up to 2 active languages / 200 concepts | Unlimited languages & concepts |
| Text-to-Speech (TTS) Audio Playback | Standard device/browser TTS | Neural / cached high-quality TTS |
| Spaced Repetition Review (SM-2) | Included | Advanced scheduling (FSRS v4.5) & custom intervals |
| Dashboard, Streaks & Daily Goal | Basic metrics & 16-week heatmap | Full historical analytics & export (CSV/Anki) |
| Immersive Reader (YouTube / Article AI Parsing) | Limited monthly imports | Unlimited AI video/audio transcription & term extraction |

*(Note: Billing integration such as Stripe/RevenueCat is scoped for the Monetization phase after core v1 logic is finalized.)*

---

## 5. Product Scope & Release Phasing

### Phase 1 (v1.0 — Core Product)
- **P0 — Universal Library & Auto-Translation**: Single-input sentence/word capture, bidirectional language detection & translation, automatic cross-language island sync on language switch, unified delete, edit, search, filter, and TTS pronunciation.
- **P0 — Spaced Repetition Review**: SM-2 active recall flashcard queue per language, keyboard shortcuts (web) and swipe gestures (mobile), auto-play audio, and real-time daily goal / streak logging.
- **P0 — Authentication, Settings & Profile**: Email/password sign-in, Guest (anonymous) mode, persistent language selection (11+ languages, lexicographically sorted), configurable daily review target, and real user profile stats.
- **P0 — Dashboard Analytics**: Live streak, due count, mastered %, total vocabulary, lifetime reviews, recovery rate, and real daily activity heatmap.

### Phase 2 (v1.1 — Immersion & Growth)
- **P1 — Immersive Reader**: Live YouTube/URL ingestion via Supabase Edge Functions, transcript display, clickable word lookup, and one-click save to Universal Library.
- **P1 — Data Portability & Notifications**: CSV/Anki export, audio speed/voice preferences, and daily study reminders.

### Phase 3 (v1.2 — Monetization & Pro)
- **P2 — Lexicor Pro Subscriptions**: Paywall gating, Stripe/RevenueCat checkout, tier entitlements, and FSRS v4.5 upgrade.

---

## 6. Key Success Metrics (KPIs)
- **Activation Rate**: % of new users who add ≥ 5 sentences and complete ≥ 1 review session within 48 hours.
- **Daily Retention (D7 / D30)**: % of users meeting their Daily Study Goal at least 4 days/week.
- **Cross-Language Adoption**: % of users who switch target languages and review synced concepts.
- **Free-to-Pro Conversion Rate**: Target 3–5% of active monthly users once Phase 3 launches.

---

## 7. Constraints, Assumptions & Risks
- **Online-First Architecture**: v1 requires active internet connectivity for Supabase cloud sync and live translation APIs.
- **Translation API Reliability**: The current prototype uses the unofficial Google Translate endpoint (`translate.googleapis.com`). For production scale, this should be proxied via a Supabase Edge Function with a fallback/paid provider (e.g., DeepL or Google Cloud Translation API) to prevent rate-limiting.
- **Supabase Security**: All `public` schema tables must enforce Row-Level Security (RLS) policies and explicit `GRANT` permissions so users can only access their own data.
