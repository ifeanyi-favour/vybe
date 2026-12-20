VYBE

Instagram-style social app built with plain HTML/CSS/JavaScript and Supabase.

Run locally:
  python3 -m http.server 4173

Then open http://localhost:4173.

The app supports authentication, password recovery, profiles, posts, likes,
comments, follows, search, messages, notifications, reports, blocks and admin
moderation.

Supabase setup:
1. For a new/empty project, review and run supabase-schema.sql in the SQL Editor.
2. Add the deployed site URL to Authentication > URL Configuration.
3. Add the trusted owner's auth user UUID to public.admin_users after signup.

Do not run the setup script on an existing project until its schema and RLS
policies have been reviewed. Back up data before any schema change. Public
storage buckets make uploaded media accessible to anyone with its URL. The
app enforces 50 MB for post media and 5 MB for avatars; Supabase enforces the
bucket's own file size limits as well.

Never share a Supabase Secret/service_role key or database password.
