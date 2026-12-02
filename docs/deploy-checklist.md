# Deploy checklist (Wave 4)

Status on 2026-12-02. The code is on `main` and every test passes: 173 unit and Function tests, and 182 Playwright tests (4 skipped). What is left needs your accounts. The full walkthrough is in `README.md` and on `/guide/`.

## Done by the team

- [x] **Supabase project "Beach day Kakashi"** (ref `kfwoslxqxftekoqhmoit`, region us-east-2):
  - migration `profiles` applied: RLS on, one read-own-row policy, signed-in users get SELECT only, signup trigger;
  - migration `revoke_rls_auto_enable_execute` applied.
- [x] **Supabase Security Advisor:** no findings after the migrations.
- [x] **Live checks against the project (2026-12-02):**
  - Auth settings: email sign-in on, Confirm email on (`mailer_autoconfirm: false`), Google **not yet enabled**.
  - Row-level security: with only the publishable key, reading `profiles`, inserting a `super_admin` row and calling `rpc/rls_auto_enable` all return `permission denied`.
  - The real `requireRole` guard against the project: no token, a garbage token and a forged JWT each give 401 "Sign in required"; a POST without the CSRF header gives 403.
  - Production build with the real values: the CSP pin writes `connect-src 'self' https://kfwoslxqxftekoqhmoit.supabase.co`, and the secret scan passes.
  - The real login page in Chromium (iPhone 13 profile) against the project:
    - a wrong password calls `POST /auth/v1/token`, gets a 400 and shows "Email or password is incorrect.";
    - signed out, `/agents/` redirects to `/login/?next=%2Fagents%2F`.

## Values for Netlify

These two values are public by design. They are safe to share because RLS is on for every table. Never use a secret key or the `service_role` key.

| Variable | Value | Netlify scope |
|---|---|---|
| `VITE_SUPABASE_URL` | `https://kfwoslxqxftekoqhmoit.supabase.co` | Builds |
| `VITE_SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_V83KnmUbcsqQWqf04HyB4g_apX_aXIP` | Builds |
| `SUPABASE_URL` | `https://kfwoslxqxftekoqhmoit.supabase.co` | Functions |
| `SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_V83KnmUbcsqQWqf04HyB4g_apX_aXIP` | Functions |
| `GITHUB_REPO` | `atilus2020-design/BeachDay-kakashi` | Functions |
| `ANTHROPIC_API_KEY` | your key (**secret**) | Functions, mark "Contains secret values" |
| `GITHUB_TOKEN` | fine-grained token (**secret**): this repo only, Contents read/write, Metadata read, with an expiry | Functions, **Production only**, secret |

Leave `OPEN_METEO_BASE`, `OPEN_METEO_MARINE_BASE`, `ANTHROPIC_BASE_URL` and `GITHUB_API_URL` unset. They are for local tests only.

## Your steps, in order

1. **Netlify:** Add new project → Import from GitHub → `BeachDay-kakashi`. The build settings come from `netlify.toml`.
2. **Netlify environment variables:** add the table above, then trigger a deploy. Note the site URL, for example `https://<site>.netlify.app`.
3. **Supabase Dashboard → Authentication:**
   - Email provider: **Confirm email** on, minimum password length **12**.
   - URL Configuration: Site URL = your site URL. Redirect URLs exactly `https://<site>/login/` and `https://<site>/login/reset/`.
   - Optional but recommended: custom SMTP. The built-in sender allows only a few auth emails per hour.
4. **Google sign-in:**
   - In Google Cloud, create an OAuth client of type *Web application*. Authorized JavaScript origin = your site. Redirect URI = `https://kfwoslxqxftekoqhmoit.supabase.co/auth/v1/callback`.
   - Paste the client ID and secret into Supabase → Authentication → Providers → Google. The Google secret goes only in Supabase.
5. **Anthropic Console:** set a monthly spend limit on the workspace that issued `ANTHROPIC_API_KEY`.
6. **Become super_admin:** sign up on the live site and confirm your email. Then run this in the Supabase SQL editor:
   ```sql
   update public.profiles p set role = 'super_admin'
   from auth.users u
   where p.id = u.id and u.email = '<your email>' and u.email_confirmed_at is not null;
   ```
   It should report `UPDATE 1`.
7. **Smoke test:**
   - `/api/forecast?beach=south-beach` returns 200.
   - Signed out, `/agents/` sends you to the login page.
   - As super_admin, chat works, and a test proposal can be rejected.
8. **Check the CSP:** `curl -sI https://<site>/` and confirm that `connect-src` names `https://kfwoslxqxftekoqhmoit.supabase.co`.
9. **Real phones:** install from Safari (Share → Add to Home Screen) and from Chrome on Android.

## Not verified from the build sandbox

- **A successful sign-in, password reset and the Google round trip:** these need a real confirmed account and Google set up, so test them during smoke test step 7.
- **External links:** the sandbox proxy blocked most documentation hosts.
- **`netlify dev`:** it needs internet access to download its Edge Functions runtime. On a normal machine, follow the README.
