-- Pickizz initial schema
-- Run: supabase db push

-- Enable required extensions
create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- Profiles table (extends auth.users)
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  username text unique not null check (username ~ '^[\w\-\.@]+$'),
  nickname text not null,
  avatar_url text,
  created_at timestamptz default now()
);

-- Streaks (view-once media)
create table public.streaks (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references public.profiles(id),
  recipient_id uuid references public.profiles(id),
  group_id uuid,
  media_url text not null,
  media_type text check (media_type in ('image','video')),
  viewed boolean default false,
  expires_at timestamptz not null,
  created_at timestamptz default now()
);

-- Permanent messages
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references public.profiles(id),
  recipient_id uuid references public.profiles(id),
  group_id uuid,
  content text not null,
  created_at timestamptz default now()
);

-- Friends
create table public.friends (
  user_id uuid references public.profiles(id),
  friend_id uuid references public.profiles(id),
  status text check (status in ('pending','accepted','blocked')) default 'pending',
  created_at timestamptz default now(),
  primary key (user_id, friend_id)
);

-- Groups
create table public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by uuid references public.profiles(id),
  created_at timestamptz default now()
);

create table public.group_members (
  group_id uuid references public.groups(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  joined_at timestamptz default now(),
  primary key (group_id, user_id)
);

-- Offline queue
create table public.offline_queue (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id),
  payload jsonb not null,
  status text default 'pending' check (status in ('pending','sent','failed')),
  attempts int default 0,
  created_at timestamptz default now()
);

-- Push subscriptions for web push
create table public.push_subscriptions (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  subscription jsonb not null,
  updated_at timestamptz default now()
);

-- Row Level Security
alter table public.profiles enable row level security;
alter table public.streaks enable row level security;
alter table public.messages enable row level security;
alter table public.friends enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.offline_queue enable row level security;
alter table public.push_subscriptions enable row level security;

-- Profiles policies
create policy "Profiles are viewable by everyone"
  on public.profiles for select using (true);

create policy "Users can insert their own profile"
  on public.profiles for insert with check (auth.uid() = id);

create policy "Users can update their own profile"
  on public.profiles for update using (auth.uid() = id);

-- Streaks policies
create policy "Users can view streaks sent to them"
  on public.streaks for select using (
    auth.uid() = recipient_id or auth.uid() = sender_id
  );

create policy "Users can insert their own streaks"
  on public.streaks for insert with check (auth.uid() = sender_id);

create policy "Users can update streaks they sent or received"
  on public.streaks for update using (
    auth.uid() = sender_id or auth.uid() = recipient_id
  );

-- Messages policies
create policy "Users can view their messages"
  on public.messages for select using (
    auth.uid() = sender_id or auth.uid() = recipient_id or
    auth.uid() in (select user_id from group_members where group_id = messages.group_id)
  );

create policy "Users can insert their own messages"
  on public.messages for insert with check (auth.uid() = sender_id);

-- Friends policies
create policy "Users can view their friends"
  on public.friends for select using (auth.uid() = user_id or auth.uid() = friend_id);

create policy "Users can manage their friend requests"
  on public.friends for insert with check (auth.uid() = user_id);

create policy "Users can update their friend status"
  on public.friends for update using (auth.uid() = user_id or auth.uid() = friend_id);

-- Groups policies
create policy "Groups are viewable by members"
  on public.groups for select using (
    auth.uid() in (select user_id from group_members where group_id = groups.id)
  );

create policy "Users can create groups"
  on public.groups for insert with check (auth.uid() = created_by);

-- Group members policies
create policy "Members viewable by group members"
  on public.group_members for select using (
    auth.uid() in (select user_id from group_members where group_id = group_members.group_id)
  );

create policy "Group creators can add members"
  on public.group_members for insert with check (
    auth.uid() in (select created_by from groups where id = group_id)
  );

-- Offline queue policies
create policy "Users can manage their offline queue"
  on public.offline_queue for all using (auth.uid() = user_id);

-- Push subscriptions policies
create policy "Users can manage their push subscription"
  on public.push_subscriptions for all using (auth.uid() = user_id);

-- Storage bucket for streaks
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'streaks',
  'streaks',
  false,
  10485760, -- 10MB
  array['image/jpeg', 'image/png', 'image/webp', 'video/webm', 'video/mp4']
);

-- Storage policies for streaks bucket
create policy "Users can upload their own streaks"
  on storage.objects for insert with check (
    bucket_id = 'streaks' and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "Users can view their streaks"
  on storage.objects for select using (
    bucket_id = 'streaks' and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "Users can delete their streaks"
  on storage.objects for delete using (
    bucket_id = 'streaks' and auth.uid()::text = (storage.foldername(name))[1]
  );

-- Auto-create profile on signup
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, nickname)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'username', 'user_' || substr(new.id::text, 1, 8)),
    coalesce(new.raw_user_meta_data->>'nickname', 'User')
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Indexes for performance
create index idx_streaks_recipient on public.streaks(recipient_id) where viewed = false;
create index idx_streaks_expires on public.streaks(expires_at) where viewed = false;
create index idx_messages_recipient on public.messages(recipient_id);
create index idx_messages_group on public.messages(group_id);
create index idx_offline_queue_user on public.offline_queue(user_id, status);