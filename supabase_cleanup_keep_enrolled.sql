-- ============================================================================
-- EduHunters - Safe Database Cleanup Script (Keep ONLY Enrolled Students & Paid Orders)
-- ============================================================================
-- IMPORTANT NOTE:
-- Deleting rows reduces Database Storage and FUTURE egress per query,
-- but it does NOT reset the current month's already-consumed Egress quota
-- (`exceed_egress_quota`). To lift the restriction immediately, either:
--   1. Upgrade your Supabase plan / remove spend cap in Dashboard > Billing, OR
--   2. Wait for the monthly billing cycle reset date in Dashboard > Usage, OR
--   3. Create a new Supabase project and import ONLY the kept rows below.
-- ============================================================================

-- STEP 1: PREVIEW (Safe - does NOT delete anything)
-- See how many rows will be KEPT vs DELETED in eduhunters_users
SELECT
  COUNT(*) FILTER (
    WHERE (enrolled_courses IS NOT NULL AND jsonb_array_length(enrolled_courses) > 0)
       OR LOWER(COALESCE(role, '')) = 'admin'
  ) AS users_to_keep,
  COUNT(*) FILTER (
    WHERE (enrolled_courses IS NULL OR jsonb_array_length(enrolled_courses) = 0)
      AND LOWER(COALESCE(role, '')) <> 'admin'
  ) AS users_to_delete
FROM public.eduhunters_users;

-- See how many rows will be KEPT vs DELETED in eduhunters_orders
SELECT
  COUNT(*) FILTER (
    WHERE is_approved = TRUE
       OR UPPER(COALESCE(status, '')) IN ('PAID', 'COMPLETED', 'APPROVED', 'SUCCESS')
  ) AS orders_to_keep,
  COUNT(*) FILTER (
    WHERE COALESCE(is_approved, FALSE) = FALSE
      AND UPPER(COALESCE(status, '')) NOT IN ('PAID', 'COMPLETED', 'APPROVED', 'SUCCESS')
  ) AS orders_to_delete
FROM public.eduhunters_orders;

-- ============================================================================
-- STEP 2: CLEANUP (Uncomment lines below ONLY after reviewing Step 1 counts
-- and exporting a backup CSV from Supabase Table Editor!)
-- ============================================================================

-- -- 2A. Delete users who have NO enrolled courses (keeps all Admins & enrolled students)
-- DELETE FROM public.eduhunters_users
-- WHERE (enrolled_courses IS NULL OR jsonb_array_length(enrolled_courses) = 0)
--   AND LOWER(COALESCE(role, '')) <> 'admin';

-- -- 2B. Delete unapproved/pending/rejected orders (keeps all PAID / COMPLETED / approved orders)
-- DELETE FROM public.eduhunters_orders
-- WHERE COALESCE(is_approved, FALSE) = FALSE
--   AND UPPER(COALESCE(status, '')) NOT IN ('PAID', 'COMPLETED', 'APPROVED', 'SUCCESS');

-- -- 2C. Optional: Keep only the latest 200 quiz submissions to shrink future egress
-- DELETE FROM public.eduhunters_quiz_submissions
-- WHERE id NOT IN (
--   SELECT id
--   FROM public.eduhunters_quiz_submissions
--   ORDER BY submitted_at DESC
--   LIMIT 200
-- );

-- -- 2D. Check size of eduhunters_site rows (main_data should stay small!)
-- SELECT id, pg_size_pretty(pg_column_size(data)) AS approx_size, updated_at
-- FROM public.eduhunters_site;
