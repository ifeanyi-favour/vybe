VYBE — connected social app preview

IN THIS VERSION
- Responsive dark VYBE interface with desktop sidebar and mobile navigation
- Supabase email/password sign-in and registration
- Home feed and text posts
- Image/video post upload (requires Storage bucket post-media)
- Likes and comments
- Profile editing and profile picture upload (requires Storage bucket avatars)
- Explore people search and follow/unfollow
- Messages and notifications are marked as coming soon

IMPORTANT
This is an early connected frontend, not a finished production social network.
Messages, notifications and real stories are not implemented. Sign in with your email;
username login is not implemented yet. Your existing Supabase project and tables are used.
No private server keys are included.

STORAGE SETUP FOR PHOTO/VIDEO UPLOADS
1. In Supabase, open Storage and create two PUBLIC buckets named exactly:
   avatars
   post-media
2. For each bucket, use Storage > Policies to add:
   - SELECT: public read access, restricted to that bucket.
   - INSERT: authenticated users only, restricted to that bucket and their own folder.
   - UPDATE and DELETE: authenticated users only, restricted to their own folder.
3. For ownership, use the first folder segment as the user ID:
   (storage.foldername(name))[1] = auth.uid()::text
   Also restrict each policy to the appropriate bucket_id.
   Do not make uploads, updates or deletes public.
4. Test with a small image first.

The existing profiles, posts, follows, likes and comments tables and RLS policies are expected.
Public buckets mean anyone with a media URL can view that media. Do not upload private content.
The 50 MB upload limit is enforced by the frontend only. Deploy to a static host for reliable use,
then configure Supabase Auth URL settings with your hosted site URL. Opening index.html locally
may work for preview but is not the recommended permanent deployment.
Never share a Supabase Secret/service_role key or database password.
