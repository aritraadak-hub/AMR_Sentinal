# AMR Sentinel — Gate G3, Gate G4 & Production Launch Runbook

**Date prepared:** 2026-12-31  
**Baseline commit:** `f2ba6cb` (Step 2F & Gate G2 **CLOSED**)  
**Status:** **READY FOR GATE G3 MANUAL EXECUTION** (`805` verified observations live & unpublished; `0` published; `0` visible in public views)

> Never commit private admin emails, passwords, UUIDs, or tokens to Git. Replace placeholders (`<...>`) **only** inside Supabase Dashboard / SQL Editor or Vercel Environment Variables.

---

## 1. Gate G3 — Private Administrator Setup (`~15 min`, Manual)

1. **Create your private admin account:**
   - **Supabase Dashboard → Authentication → Users → Add user → Create new user** (or Invite).
   - Verify public email signup (**`HD-3`**) remains **OFF**.
2. **Assign the `'admin'` role privately in Supabase SQL Editor:**
   ```sql
   BEGIN;
   INSERT INTO public.user_roles (user_id, role)
   SELECT id, 'admin'
   FROM auth.users
   WHERE lower(email) = lower('<YOUR_PRIVATE_EMAIL>')
   ON CONFLICT DO NOTHING;
   COMMIT;
   ```
3. **Verify strictly by non-PII counts (`SELECT`-only):**
   ```sql
   SELECT
     (SELECT COUNT(*) FROM public.user_profiles) AS profile_count,
     (SELECT COUNT(*) FROM public.user_roles WHERE role = 'admin') AS admin_role_count,
     (SELECT COUNT(*) FROM public.resistance_observations WHERE is_published = true) AS published_observations;
   ```
   - **Expected:** `profile_count = 1`, `admin_role_count = 1`, `published_observations = 0`.
4. **MFA (`D7`):** Enable TOTP MFA on your Supabase admin account (or document timeline before granting additional curator/admin accounts).
5. Share **only** the 3 anonymous counts above to close Gate G3.

---

## 2. Gate G4 — Controlled Publication (`~30 min`, Strictly After G3 + Explicit Approval)

Migration `0007` enforces this **exact dependency order** (running out of order raises `ERRCODE = '22023'`):
1. Reference records (`countries`, `data_sources`, `organisms`, `antibiotics` — plus `regions` if used)
2. Observations: `curator_review_observation(..., 'verified', true, rationale)` → `admin_set_observation_publication(..., true, rationale)`
3. Datasets: `admin_set_dataset_publication(p_dataset_id, true, rationale)`
4. Readiness check: `review_dataset_publish_readiness(p_dataset_id)` → confirm `ready_for_public_view = true`

### Dry-Run / Preview Counts Before Publishing (`SELECT`-only)
```sql
SELECT d.id, d.slug, COUNT(ro.id) AS staged_rows,
       COUNT(ro.id) FILTER (WHERE ro.reported_measure_type = 'resistant') AS r_rows,
       COUNT(ro.id) FILTER (WHERE ro.reported_measure_type = 'susceptible') AS s_rows,
       COUNT(ro.id) FILTER (WHERE ro.reported_measure_type = 'intermediate') AS i_rows
FROM public.datasets d
LEFT JOIN public.resistance_observations ro ON ro.dataset_id = d.id
GROUP BY d.id, d.slug
ORDER BY d.slug;
```
*Expected:* `icmr-amrsn-annual-report-2023` (`715`: `711` S + `4` I), `narsnet-india-annual-report-2019` (`36` R), `2020` (`24` R), `2021` (`30` R) → **`805` total**.

### Execution Template *(Run ONLY After Explicit G4 Approval — Replace `<ADMIN_UUID>` Privately in SQL Editor)*
> In SQL Editor, `auth.uid()` is `NULL` by default, so temporarily impersonate your admin JWT **inside the transaction** (`SET LOCAL ROLE authenticated`). Nothing runs unless you explicitly execute it.

```sql
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config(
  'request.jwt.claims',
  json_build_object('sub', '<YOUR_ADMIN_UUID>', 'role', 'authenticated')::text,
  true
);

-- 1. Publish verified parent reference records
--    (countries=1, data_sources=2, organisms=7, antibiotics=35)
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT id FROM public.countries WHERE iso3_code = 'IND' LOOP
    PERFORM public.admin_set_reference_publication('countries', r.id, true, 'Gate G4 approved India reference');
  END LOOP;
  FOR r IN SELECT id FROM public.data_sources WHERE code IN ('icmr-amrsn', 'narsnet') LOOP
    PERFORM public.admin_set_reference_publication('data_sources', r.id, true, 'Gate G4 approved primary surveillance source');
  END LOOP;
  FOR r IN SELECT id FROM public.organisms LOOP
    PERFORM public.admin_set_reference_publication('organisms', r.id, true, 'Gate G4 approved 7 verified organisms');
  END LOOP;
  FOR r IN SELECT id FROM public.antibiotics LOOP
    PERFORM public.admin_set_reference_publication('antibiotics', r.id, true, 'Gate G4 approved 35 verified antibiotics');
  END LOOP;
END;
$$;

-- 2. Verify & publish the 805 staged observations (keeps R/S/I strictly separate)
DO $$
DECLARE o record;
BEGIN
  FOR o IN SELECT id FROM public.resistance_observations WHERE data_quality_status = 'pending' LOOP
    PERFORM public.curator_review_observation(o.id, 'verified', true, 'Gate G4 approved post-U1-U8 scientific review');
    PERFORM public.admin_set_observation_publication(o.id, true, 'Gate G4 controlled publication');
  END LOOP;
END;
$$;

-- 3. Publish the 4 verified datasets
DO $$
DECLARE d record;
BEGIN
  FOR d IN SELECT id FROM public.datasets WHERE slug IN (
    'icmr-amrsn-annual-report-2023',
    'narsnet-india-annual-report-2019',
    'narsnet-india-annual-report-2020',
    'narsnet-india-annual-report-2021'
  ) LOOP
    PERFORM public.admin_set_dataset_publication(d.id, true, 'Gate G4 approved dataset publication');
  END LOOP;
END;
$$;

-- 4. Inspect readiness before committing
SELECT slug, public.review_dataset_publish_readiness(id) AS readiness
FROM public.datasets
ORDER BY slug;

COMMIT;
```

### Emergency Instant Rollback (Hides Everything Immediately)
If any issue is discovered after Gate G4, run inside SQL Editor as admin (replaces `is_published` back to `false`; public views return `0` immediately on the next read):
```sql
UPDATE public.datasets SET is_published = false, status = 'validated';
UPDATE public.resistance_observations SET is_published = false;
```

---

## 3. Real-Data Dashboard Validation Checklist *(Post-G4)*
Verify live against Supabase RLS (zero synthetic data active — confirm **Verified Published** pill is selected):
- [ ] `/dashboard`: `R = 90`, `S = 711`, `I = 4`, `NS = 0` (`—` empty state, never `0%`); `33` small-sample warnings tracked; year dropdown reflects `2017–2023` (or `2019–2021` in `R` mode).
- [ ] `/explorer`: Specimen Scope & Source Ref columns populated; **`n<30`** badges appear on small samples; **`% suppressed in PDF`** badges appear on the `26` suppressed-`%` pilot rows; CSV/JSON export says `verified` (not `synthetic_demo`).
- [ ] `/trends`: `R` mode plots `2019–2021` (`E. coli`, `S. aureus`); missing years break cleanly (no interpolated lines across gaps).
- [ ] `/map`: Displays regional aggregates strictly scoped to selected `R`/`S`/`I`/`NS` mode.
- [ ] `/datasets`: Shows **`4` published datasets** dynamically in both the live RLS card and `Published (Live)` KPI card.
- [ ] `/organisms`: Lists **`7` organisms** with valid NCBI links (`562`, `1280`), `mrsa` marked **Phenotype subset** of *S. aureus* with `—` taxon ID.
- [ ] `/antibiotics`: Lists **`35` antimicrobial agents** with verified ATC/AWaRe/EML badges and `—` for route-dependent/unverified `NULL` fields.
- [ ] `/api/health/database`: Returns HTTP `200` (`"status": "connected"`).

---

## 4. Vercel Deployment & Final Launch Checklist

1. **Vercel Environment Variables** *(Production + Preview; never commit `.env.local`)*:
   - `NEXT_PUBLIC_SITE_URL` = `https://<your-production-domain>`
   - `NEXT_PUBLIC_SUPABASE_URL` = `https://<project-ref>.supabase.co`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY` = `<anon-key>`
   - **Never** add `SUPABASE_SERVICE_ROLE_KEY` with a `NEXT_PUBLIC_` prefix.
2. **Deploy Vercel Preview first:** Confirm build green, smoke-test all `14` routes + `/api/health/database` + `/robots.txt` + `/sitemap.xml` + 4 security headers (`nosniff`, `DENY`, `referrer-policy`, `x-powered-by` removed), zero console/404 errors, mobile `390px` & desktop `1280px`.
3. **Final manual accessibility QA:** Complete [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md) with NVDA (Windows) and/or VoiceOver (macOS/iOS).
4. **Promote to Production:** Attach custom domain, re-check `/robots.txt` & `/sitemap.xml` use the production domain, and verify `/api/health/database` returns HTTP `200`.
