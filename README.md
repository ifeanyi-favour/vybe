# VYBE

A responsive Instagram-style social app built with plain HTML/CSS/JavaScript and Supabase.

## Features

- Email/password authentication
- Unique public usernames
- Text, image and video posts
- Likes and comments
- Following and personalized feed
- Profile editing and profile photos
- User search
- Follow/unfollow and user blocking
- User reports and admin moderation
- Direct messages
- Notifications
- Password recovery
- Dark and light themes
- Responsive desktop and mobile navigation

## Run locally

The app can be served by any static HTTP server:

```bash
python3 -m http.server 4173
```

Open `http://localhost:4173`.

## Install VYBE on a phone

VYBE is installable from its HTTPS website. On Android, open VYBE in Chrome and choose **Install VYBE** or **Install app** from the browser menu. On iPhone, open VYBE in Safari, tap **Share**, then **Add to Home Screen**.

The service worker caches only the app shell and static brand icons. Signing in, feeds, uploads, and other Supabase features still require an internet connection; Supabase and user content are not cached by the service worker.

## Supabase setup

1. Create or open your Supabase project.
2. For a **new/empty project**, review `supabase-schema.sql`, then run it in the Supabase SQL Editor. It creates the tables and access rules needed by the app.
3. In Authentication > URL Configuration, add the deployed site URL to **Redirect URLs**.
4. After the first account is created, add only the trusted project owner to `public.admin_users` using that account's UUID from Authentication > Users. Do not grant admin access to untrusted accounts.

If you already use this Supabase project, **do not run the setup script yet**. First check Table Editor for `profiles`, `posts`, `likes`, `comments`, `follows`, `messages`, and `notifications`. Existing tables or policies may need a migration rather than a fresh setup. Back up any existing data before schema changes.

The SQL creates the profiles, posts, likes, comments, follows, blocks, reports, bans, admin roles, messages and notifications tables, enables RLS, creates notification triggers, and configures the `avatars` and `post-media` storage buckets. Public buckets expose uploaded files to anyone with their media URL; upload policies restrict writes to each authenticated user's folder.
