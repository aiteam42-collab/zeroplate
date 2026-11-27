# ZeroPlate

Food rescue marketplace for Bengaluru. Bakeries and restaurants list surplus food at a discount for nearby customers; anything that can't be sold at a profit goes free to verified charities.

> **Status:** Phase 0 — scaffold, design system and layout shell. The full README (architecture diagram, how the forecast and pricing work, demo accounts, what is simulated) is completed in Phase 8.

## Stack
Next.js 16 (App Router, TypeScript strict) · Tailwind CSS 4 · Supabase (Postgres + PostGIS, Auth, Realtime, RLS, pg_cron) · Vercel. AI runs in the browser with no API key (see `docs/DECISIONS.md`).

## Run locally
```bash
npm install
cp .env.example .env.local   # then fill in the values
npm run dev                  # http://localhost:3000
```

## Checks
```bash
npm run typecheck
npm run lint
npm test
npm run build
```

## Pages so far
- `/` — landing page
- `/design` — design system (colours, type, buttons, badges, forms, cards, skeletons, toasts, dark mode)
