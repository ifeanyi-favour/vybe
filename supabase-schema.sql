-- Run this in Supabase SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique,
  display_name text not null,
  bio text not null default '',
  avatar_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  content text not null default '' check (char_length(content) <= 2000),
  media_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(post_id,user_id)
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  content text not null check (char_length(content) between 1 and 500),
  created_at timestamptz not null default now()
);

create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(follower_id,following_id),
  check (follower_id <> following_id)
);

create table if not exists public.admin_users (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.banned_users (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  reason text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.blocks (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(blocker_id,blocked_id),
  check (blocker_id <> blocked_id)
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('user','post','comment')),
  target_id text not null,
  reported_user uuid references public.profiles(id) on delete set null,
  reason text not null check (char_length(reason) between 1 and 500),
  status text not null default 'open' check (status in ('open','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  content text not null check (char_length(content) between 1 and 2000),
  read boolean not null default false,
  created_at timestamptz not null default now(),
  check (sender_id <> recipient_id)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  post_id uuid references public.posts(id) on delete cascade,
  type text not null check (type in ('like','comment','follow')),
  read boolean not null default false,
  created_at timestamptz not null default now(),
  unique(user_id,actor_id,post_id,type)
);

create index if not exists posts_created_at_idx on public.posts(created_at desc);
create index if not exists posts_user_created_at_idx on public.posts(user_id,created_at desc);
create index if not exists comments_post_created_at_idx on public.comments(post_id,created_at);
create index if not exists messages_sender_created_at_idx on public.messages(sender_id,created_at desc);
create index if not exists messages_recipient_created_at_idx on public.messages(recipient_id,created_at desc);
create index if not exists notifications_user_created_at_idx on public.notifications(user_id,created_at desc);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (select 1 from public.admin_users where user_id = auth.uid())
$$;

create or replace function public.is_banned()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (select 1 from public.banned_users where user_id = auth.uid())
$$;

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.likes enable row level security;
alter table public.comments enable row level security;
alter table public.follows enable row level security;
alter table public.admin_users enable row level security;
alter table public.banned_users enable row level security;
alter table public.blocks enable row level security;
alter table public.reports enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;

drop policy if exists "Profiles are public" on public.profiles;
create policy "Profiles are public" on public.profiles for select using (true);
drop policy if exists "Users insert their profile" on public.profiles;
create policy "Users insert their profile" on public.profiles for insert to authenticated with check (auth.uid()=id);
drop policy if exists "Users update their profile" on public.profiles;
create policy "Users update their profile" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);

drop policy if exists "Posts are public" on public.posts;
create policy "Posts are public" on public.posts for select using (true);
drop policy if exists "Users create posts" on public.posts;
create policy "Users create posts" on public.posts for insert to authenticated with check (auth.uid()=user_id);
drop policy if exists "Banned users cannot create posts" on public.posts;
create policy "Banned users cannot create posts" on public.posts as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Users delete own posts" on public.posts;
create policy "Users delete own posts" on public.posts for delete to authenticated using (auth.uid()=user_id);
drop policy if exists "Admins delete posts" on public.posts;
create policy "Admins delete posts" on public.posts for delete to authenticated using (public.is_admin());
drop policy if exists "Users update own posts" on public.posts;
create policy "Users update own posts" on public.posts for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
drop policy if exists "Admins update posts" on public.posts;
create policy "Admins update posts" on public.posts for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Likes are public" on public.likes;
create policy "Likes are public" on public.likes for select using (true);
drop policy if exists "Users create likes" on public.likes;
create policy "Users create likes" on public.likes for insert to authenticated with check (auth.uid()=user_id);
drop policy if exists "Banned users cannot like" on public.likes;
create policy "Banned users cannot like" on public.likes as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Users delete own likes" on public.likes;
create policy "Users delete own likes" on public.likes for delete to authenticated using (auth.uid()=user_id);

drop policy if exists "Comments are public" on public.comments;
create policy "Comments are public" on public.comments for select using (true);
drop policy if exists "Users create comments" on public.comments;
create policy "Users create comments" on public.comments for insert to authenticated with check (auth.uid()=user_id);
drop policy if exists "Banned users cannot comment" on public.comments;
create policy "Banned users cannot comment" on public.comments as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Users delete own comments" on public.comments;
create policy "Users delete own comments" on public.comments for delete to authenticated using (auth.uid()=user_id);
drop policy if exists "Admins delete comments" on public.comments;
create policy "Admins delete comments" on public.comments for delete to authenticated using (public.is_admin());

drop policy if exists "Follows are public" on public.follows;
create policy "Follows are public" on public.follows for select using (true);
drop policy if exists "Users create follows" on public.follows;
create policy "Users create follows" on public.follows for insert to authenticated with check (auth.uid()=follower_id);
drop policy if exists "Banned users cannot follow" on public.follows;
create policy "Banned users cannot follow" on public.follows as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Users delete own follows" on public.follows;
create policy "Users delete own follows" on public.follows for delete to authenticated using (auth.uid()=follower_id);

drop policy if exists "Users read own admin status" on public.admin_users;
create policy "Users read own admin status" on public.admin_users for select to authenticated using (auth.uid()=user_id or public.is_admin());

drop policy if exists "Users read own ban status" on public.banned_users;
create policy "Users read own ban status" on public.banned_users for select to authenticated using (auth.uid()=user_id or public.is_admin());
drop policy if exists "Admins ban users" on public.banned_users;
create policy "Admins ban users" on public.banned_users for insert to authenticated with check (public.is_admin());
drop policy if exists "Admins unban users" on public.banned_users;
create policy "Admins unban users" on public.banned_users for delete to authenticated using (public.is_admin());

drop policy if exists "Users read blocks involving them" on public.blocks;
create policy "Users read blocks involving them" on public.blocks for select to authenticated using (auth.uid()=blocker_id or auth.uid()=blocked_id);
drop policy if exists "Users block accounts" on public.blocks;
create policy "Users block accounts" on public.blocks for insert to authenticated with check (auth.uid()=blocker_id);
drop policy if exists "Banned users cannot block" on public.blocks;
create policy "Banned users cannot block" on public.blocks as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Users remove own blocks" on public.blocks;
create policy "Users remove own blocks" on public.blocks for delete to authenticated using (auth.uid()=blocker_id);

drop policy if exists "Users create reports" on public.reports;
create policy "Users create reports" on public.reports for insert to authenticated with check (auth.uid()=reporter_id);
drop policy if exists "Admins read reports" on public.reports;
create policy "Admins read reports" on public.reports for select to authenticated using (public.is_admin());
drop policy if exists "Admins update reports" on public.reports;
create policy "Admins update reports" on public.reports for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Users read own messages" on public.messages;
create policy "Users read own messages" on public.messages for select to authenticated using (auth.uid()=sender_id or auth.uid()=recipient_id);
drop policy if exists "Users send messages" on public.messages;
create policy "Users send messages" on public.messages for insert to authenticated with check (auth.uid()=sender_id);
drop policy if exists "Banned users cannot send messages" on public.messages;
create policy "Banned users cannot send messages" on public.messages as restrictive for insert to authenticated with check (not public.is_banned() or public.is_admin());
drop policy if exists "Blocked users cannot message each other" on public.messages;
create policy "Blocked users cannot message each other" on public.messages as restrictive for insert to authenticated with check (
  not exists (
    select 1 from public.blocks b
    where (b.blocker_id=auth.uid() and b.blocked_id=recipient_id)
       or (b.blocker_id=recipient_id and b.blocked_id=auth.uid())
  )
);
drop policy if exists "Recipients mark messages read" on public.messages;
create policy "Recipients mark messages read" on public.messages for update to authenticated using (auth.uid()=recipient_id) with check (auth.uid()=recipient_id);

drop policy if exists "Users read own notifications" on public.notifications;
create policy "Users read own notifications" on public.notifications for select to authenticated using (auth.uid()=user_id);
drop policy if exists "Users mark own notifications read" on public.notifications;
create policy "Users mark own notifications read" on public.notifications for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);

revoke all on function public.is_admin() from public;
revoke all on function public.is_banned() from public;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_banned() to authenticated;

-- A recipient may update only the read flag, not rewrite or reassign a message.
revoke update on public.messages from authenticated;
grant update (read) on public.messages to authenticated;

-- A user may update only their own notification's read flag.
revoke update on public.notifications from authenticated;
grant update (read) on public.notifications to authenticated;

create or replace function public.notify_like()
returns trigger language plpgsql security definer set search_path=public as $$
declare owner_id uuid;
begin
  select user_id into owner_id from public.posts where id=NEW.post_id;
  if owner_id is not null and owner_id<>NEW.user_id then
    insert into public.notifications(user_id,actor_id,post_id,type)
    values(owner_id,NEW.user_id,NEW.post_id,'like')
    on conflict do nothing;
  end if;
  return NEW;
end $$;

create or replace function public.notify_comment()
returns trigger language plpgsql security definer set search_path=public as $$
declare owner_id uuid;
begin
  select user_id into owner_id from public.posts where id=NEW.post_id;
  if owner_id is not null and owner_id<>NEW.user_id then
    insert into public.notifications(user_id,actor_id,post_id,type)
    values(owner_id,NEW.user_id,NEW.post_id,'comment')
    on conflict do nothing;
  end if;
  return NEW;
end $$;

create or replace function public.notify_follow()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.notifications(user_id,actor_id,type)
  values(NEW.following_id,NEW.follower_id,'follow')
  on conflict do nothing;
  return NEW;
end $$;

drop trigger if exists on_like_notify on public.likes;
create trigger on_like_notify after insert on public.likes for each row execute function public.notify_like();
drop trigger if exists on_comment_notify on public.comments;
create trigger on_comment_notify after insert on public.comments for each row execute function public.notify_comment();
drop trigger if exists on_follow_notify on public.follows;
create trigger on_follow_notify after insert on public.follows for each row execute function public.notify_follow();

insert into storage.buckets(id,name,public) values('avatars','avatars',true),('post-media','post-media',true)
on conflict(id) do update set public=excluded.public;

drop policy if exists "Public avatars read" on storage.objects;
create policy "Public avatars read" on storage.objects for select using (bucket_id='avatars');
drop policy if exists "Users upload avatars" on storage.objects;
create policy "Users upload avatars" on storage.objects for insert to authenticated with check (bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Users update avatars" on storage.objects;
create policy "Users update avatars" on storage.objects for update to authenticated using (bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Users delete avatars" on storage.objects;
create policy "Users delete avatars" on storage.objects for delete to authenticated using (bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);

drop policy if exists "Public post media read" on storage.objects;
create policy "Public post media read" on storage.objects for select using (bucket_id='post-media');
drop policy if exists "Users upload post media" on storage.objects;
create policy "Users upload post media" on storage.objects for insert to authenticated with check (bucket_id='post-media' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Users update post media" on storage.objects;
create policy "Users update post media" on storage.objects for update to authenticated using (bucket_id='post-media' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Users delete post media" on storage.objects;
create policy "Users delete post media" on storage.objects for delete to authenticated using (bucket_id='post-media' and (storage.foldername(name))[1]=auth.uid()::text);
