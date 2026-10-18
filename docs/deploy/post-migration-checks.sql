-- ==============================================================================
-- Post-Migration 018-019 Read-Only Verification Script
-- Target: Supabase PostgreSQL (Production / Staging)
-- Safety: READ-ONLY (SELECT only). Contains NO UPDATE, DELETE, INSERT, ALTER, DROP.
-- ==============================================================================

-- 1. Verify Alembic schema migration head is strictly at '019'
SELECT 
    version_num AS alembic_head_revision
FROM alembic_version;

-- 2. Verify schema structure of newly added columns in user_profiles (018 and 019)
SELECT 
    column_name, 
    data_type, 
    is_nullable, 
    column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'user_profiles'
  AND column_name IN (
    'has_password',
    'password_prompt_count',
    'password_prompt_last_at',
    'ad_free_scans_used'
  )
ORDER BY column_name;

-- 3. Verify distribution of has_password flag across user_profiles
SELECT 
    has_password, 
    COUNT(*) AS total_profiles
FROM public.user_profiles
GROUP BY has_password
ORDER BY has_password;

-- 4. Count Google OAuth users who do not yet have an independent password set
-- (Requires SELECT permission on auth.users and auth.identities)
SELECT 
    COUNT(DISTINCT au.id) AS google_users_without_password_count
FROM auth.users au
JOIN public.user_profiles up ON up.user_id = au.id
WHERE (
    au.raw_app_meta_data->>'provider' = 'google'
    OR EXISTS (
        SELECT 1 
        FROM auth.identities ai 
        WHERE ai.user_id = au.id 
          AND ai.provider = 'google'
    )
)
AND (au.encrypted_password IS NULL OR au.encrypted_password = '')
AND (au.raw_user_meta_data->>'mupy_password_set' IS NULL OR au.raw_user_meta_data->>'mupy_password_set' <> 'true')
AND up.has_password = false;

-- 5. Breakdown of password_prompt_count for users without password (should be between 0 and 10)
SELECT 
    password_prompt_count,
    COUNT(*) AS profile_count
FROM public.user_profiles
WHERE has_password = false
GROUP BY password_prompt_count
ORDER BY password_prompt_count;

-- 6. Distribution of ad_free_scans_used across user profiles (default 0, bounded 0..100)
SELECT 
    ad_free_scans_used,
    COUNT(*) AS profile_count
FROM public.user_profiles
GROUP BY ad_free_scans_used
ORDER BY ad_free_scans_used;

-- 7. Confirm presence of both public.user_profiles and auth.users in current database
SELECT 
    table_schema, 
    table_name 
FROM information_schema.tables 
WHERE (table_schema = 'public' AND table_name = 'user_profiles')
   OR (table_schema = 'auth' AND table_name = 'users')
ORDER BY table_schema, table_name;
