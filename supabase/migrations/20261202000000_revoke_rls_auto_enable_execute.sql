-- Security Advisor (lints 0028/0029) flagged public.rls_auto_enable(), a SECURITY DEFINER event-trigger helper
-- that Supabase creates for projects with automatic RLS enabled, as callable via /rest/v1/rpc by anon and
-- authenticated. Event triggers run without API callers needing EXECUTE, so revoke it.
-- Projects created without that helper can skip this migration (the function will not exist).
do $$
begin
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
             where n.nspname = 'public' and p.proname = 'rls_auto_enable') then
    revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end $$;
