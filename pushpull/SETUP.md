# PushPull setup: Supabase + email sign-in

The app works without signing in (sets are saved on the device). Signing in with an email and password keeps a person's history on every device.

## Already done
- Supabase project `pushpull` (`https://ywaieifdamcfdpglyafd.supabase.co`)
- Table `workout_sets` from `supabase.sql`, with Row Level Security so each person only sees their own sets
- The project URL and publishable key are in `index.html`

## Supabase settings to check
1. **Authentication → Sign In / Providers → Email**: keep it on.
   - **Confirm email** on: people must click a link in their inbox before they can sign in. Supabase's built-in mailer only sends a few emails per hour, so this can block new sign-ups when several people join at once.
   - **Confirm email** off: people are signed in right after creating an account. Simplest for now.
2. **Authentication → URL Configuration**:
   - Site URL: `https://ayoshi.app/pushpull/`
   - Redirect URLs: add `https://ayoshi.app/pushpull/` (used by confirmation and password-reset links)

## Never publish
The `sb_secret_…` / `service_role` key. Only the publishable key belongs in `index.html`.
