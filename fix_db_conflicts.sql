-- ===========================================
-- BRAHVEX DATABASE & STORAGE FIX SCRIPT (SAFE MODE)
-- ===========================================

-- 1. Create the Storage Bucket for Profile Pictures (if missing)
insert into storage.buckets (id, name, public)
values ('profile_pictures', 'profile_pictures', true)
on conflict (id) do nothing;

-- 2. Drop existing policies to avoid "already exists" errors
drop policy if exists "Public Access" on storage.objects;
drop policy if exists "User Upload" on storage.objects;
drop policy if exists "User Update" on storage.objects;
drop policy if exists "User Delete" on storage.objects;

-- 3. Re-create Storage Policies

-- Allow ANYONE to view profile pictures (Public)
create policy "Public Access"
  on storage.objects for select
  using ( bucket_id = 'profile_pictures' );

-- Allow Authenticated Users to UPLOAD their own picture
create policy "User Upload"
  on storage.objects for insert
  with check ( 
    bucket_id = 'profile_pictures' 
    and auth.role() = 'authenticated'
  );

-- Allow Authenticated Users to UPDATE their own picture
create policy "User Update"
  on storage.objects for update
  using ( bucket_id = 'profile_pictures' and auth.uid() = owner )
  with check ( bucket_id = 'profile_pictures' and auth.uid() = owner );

-- Allow Authenticated Users to DELETE their own picture
create policy "User Delete"
  on storage.objects for delete
  using ( bucket_id = 'profile_pictures' and auth.uid() = owner );


-- 4. Fix 'passwords' Table Schema (Add updated_at if missing)
do $$
begin
  if not exists (select 1 from information_schema.columns where table_name = 'passwords' and column_name = 'updated_at') then
    alter table public.passwords add column updated_at timestamp with time zone default now();
  end if;
end $$;


-- 5. Enforce UNIQUE Usernames (Drop constraint first to be safe, then add)
alter table public.users drop constraint if exists users_username_key;
alter table public.users add constraint users_username_key unique (username);


-- 6. Enable Row Level Security (RLS) & Policies

-- Enable RLS
alter table public.users enable row level security;
alter table public.passwords enable row level security;

-- Drop existing table policies to facilitate update
drop policy if exists "Enable update for users based on id" on public.users;
drop policy if exists "Enable update for own password" on public.passwords;
drop policy if exists "Enable insert for authenticated users only" on public.users;
drop policy if exists "Enable insert for own password" on public.passwords;
drop policy if exists "Enable read access for all users" on public.users;
drop policy if exists "Enable read access for own password" on public.passwords;

-- Re-create USERS TABLE policies
create policy "Enable read access for all users" on public.users for select using (true);
create policy "Enable update for users based on id" on public.users for update using (auth.uid() = id) with check (auth.uid() = id);
create policy "Enable insert for authenticated users only" on public.users for insert with check (auth.uid() = id);

-- Re-create PASSWORDS TABLE policies
create policy "Enable read access for own password" on public.passwords for select using (auth.uid() = id);
create policy "Enable update for own password" on public.passwords for update using (auth.uid() = id) with check (auth.uid() = id);
create policy "Enable insert for own password" on public.passwords for insert with check (auth.uid() = id);
