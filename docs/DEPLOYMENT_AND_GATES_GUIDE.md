# AMR Sentinel — Deployment & Approval Gates Guide (Solo Developer Edition)

**Audience:** Project owner working independently without a separate database reviewer  
**Updated:** 2026-12-31  
**Current State:** Offline phase complete; **`164` pilot records unpublished**; **Gate G2 pending**

---

## 1. Plain-Language Guide to the Remaining Gates

Think of the gates as safety locks so you never accidentally expose unfinished data or lock yourself out of your own database:

| Gate | What It Actually Means (Simple Words) | Status |
| --- | --- | :---: |
| **G1** | *"Okay to write down the draft SQL for login/roles, without running it."* | **Done** (`2e8fca6`) |
| **G2** | *"Double-check the draft SQL, turn off public self-signup, run Migration `0006`, and save proof that all `164` pilot rows stayed hidden."* | **Pending** *(your next live lock)* |
| **G3** | *"Invite yourself as the first `admin` account, run the one-time private admin bootstrap SQL, then connect live login to the app."* | **Waiting on G2** |
| **G4** | *"Only after you personally verify a real observation against its source PDF, mark it verified/published."* | **Waiting on G3** |
| **Phase 8** | *"Turn on mandatory admin 2FA (MFA), do a quick manual screen-reader check, and ship the live production site."* | **Planned** |

---

## 2. How to Safely Handle Gate G2 as a Solo Developer

Since you do **not** have a second database reviewer, do this safely in two steps instead of rushing your main database:

1. **Practice on a free scratch Supabase project first:**
   - Create a temporary second Supabase project with **zero real data**.
   - Run Migrations `0001` → `0005`, then `0006`, then `verify_migration_0006.sql`.
   - Confirm everything runs without errors and test locking down `anon`/`researcher`.
2. **Only then touch your main Supabase project:**
   - In **Supabase Dashboard → Authentication**: turn **Allow new users to sign up = OFF**, set **minimum password length to `>= 12`**, and limit **Site/Redirect URLs** to your approved URLs (`HD-3`).
   - Export a quick read-only CSV snapshot of `resistance_observations` confirming **`164` rows, `0` published**.
   - Run `supabase/migrations/20261230000006_auth_and_roles.sql` in **Supabase SQL Editor**.
   - Run `supabase/verification/verify_migration_0006.sql` and save the `V1`–`V13` outputs (`V13` must still show **`164` unpublished rows** and **`0` leftover `@example.invalid` test users**).
   - *(Optional extra confidence: ask a mentor or classmate to skim the 6 functions in `0006` before running on your main project.)*

---

## 3. Simple Vercel Deployment Guide (Offline Preview First!)

You can safely deploy the **current offline preview** to Vercel right now — **zero Supabase keys are needed** while all pages run on synthetic demo data:

1. Sign in to [Vercel](https://vercel.com) and click **Add New → Project**.
2. Import your GitHub repository: `aritraadak-hub/AMR_Sentinal` (branch `main`).
3. Keep the auto-detected **Next.js** settings (`npm run build`, default output).
4. **Do NOT add `SUPABASE_SERVICE_ROLE_KEY`** for the offline preview. *(Only add `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` later if you want `/api/health/database` active.)*
5. Click **Deploy**. Vercel builds all `15` routes cleanly.
6. After deploy, verify:
   - `/` loads cleanly with `"Offline Preview"` badge.
   - `/dashboard`, `/map`, `/explorer`, `/trends`, `/datasets`, `/research`, `/methodology`, `/about` all return HTTP `200`.
   - CSV/JSON export downloads work cleanly.
   - No real credentials or unpublished pilot records appear anywhere.

---

## 4. Exact Manual Actions Left for You

1. **Test the offline site yourself** (optional local run: `npm run dev`) or deploy the offline preview to Vercel (Section 3).
2. **Run a quick manual screen-reader check** when ready using [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md) (NVDA on Windows or VoiceOver on Mac/iPhone — currently marked pending).
3. **When ready for live login/roles (Gate G2):** Follow Section 2 (scratch Supabase project → `HD-3` dashboard settings → baseline snapshot → run `0006` + `verify_migration_0006.sql` → save `V1`–`V13` CSVs).
4. **After G2 passes (Gate G3):** Invite your own private email via **Supabase Dashboard → Authentication → Users** (never commit emails/UUIDs to Git), run the one-time private `admin` bootstrap SQL, then enable live `@supabase/ssr` wiring (`M3`–`M5`).
5. **Before publishing any real data (Gate G4):** Personally double-check each observation against the original PDF table, page, footnote, and `R`/`S`/`I`/`NS` label.
6. **Before public launch (Phase 8):** Enable mandatory TOTP MFA on your `admin` account (`D7`) and complete the manual screen-reader checklist (`HD-4`).

---

## 5. Rollback Reminder

- For Vercel UI deploys: click **Deployments → Previous Deployment → Instant Rollback**.
- For Migration `0006`: a commented, non-destructive reverse-order rollback script sits at the bottom of `supabase/migrations/20261230000006_auth_and_roles.sql`. It preserves Migrations `0001`–`0005`, `auth.users`, and all `164` pilot observations.
