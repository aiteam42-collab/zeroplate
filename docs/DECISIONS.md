# Decisions log

Choices made where the spec was ambiguous or had to change. Newest last.

| # | Date | Decision | Why |
|---|------|----------|-----|
| 1 | 2026-11-27 | City is **Bengaluru**; seed neighbourhoods are Indiranagar, Koramangala and HSR Layout. | Chosen by the team. |
| 2 | 2026-11-27 | **No AI API key.** `AI_PROVIDER` is `BROWSER` (free models running in the vendor's browser via Transformers.js) or `MOCK`. Anthropic/Gemini providers are dropped. | Team decision: no paid API integrations. Photo counts come from an on-device zero-shot object detector queried with the vendor's menu item names; voice uses the browser's speech recognition plus a rule-based parser (English + Hindi number words, fuzzy menu matching). MOCK is labelled and used in tests and as the fallback. |
| 3 | 2026-11-27 | Demand pacing is stored as one checkpoint (`listings.pace_paused_progress`). While sales run >1.2× ahead of expected, the live price holds at that checkpoint; once time catches up the normal decay resumes. | Keeps price a deterministic function of the listing row + time, so SQL and TypeScript agree without a cron job. |
| 4 | 2026-11-27 | Admin role can't be chosen at signup; the seed script creates the admin, and users can't change their own role. | Security. |
| 5 | 2026-11-27 | Added `menu_items.avg_weight_g` (default 100 g). | "kg rescued" needs a weight per item. |
| 6 | 2026-11-27 | UI components are written in the shadcn/ui style (Radix + cva + Tailwind) by hand rather than via the shadcn CLI. | Same result, fewer moving parts; components live in `components/ui`. |
| 7 | 2026-11-27 | Inter is self-hosted via `@fontsource-variable/inter`. | Builds don't depend on reaching Google Fonts. |
| 8 | 2026-11-27 | Next.js 16 calls middleware **Proxy** (`proxy.ts`). Auth redirects in Phase 1 use it. | Framework change. |
