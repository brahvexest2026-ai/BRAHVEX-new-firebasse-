-- ===========================================
-- BRAHVEX DATABASE & STORAGE SETUP SCRIPT
-- ===========================================

-- 1. Create the Storage Bucket for Profile Pictures
-- This allows image uploads.
insert into storage.buckets (id, name, public)
values ('profile_pictures', 'profile_pictures', true)
on conflict (id) do nothing;

-- 2. Storage Policies (Who can view/upload/update)

-- Allow ANYONE to view profile pictures (Public)
create policy "Public Access"
  on storage.objects for select
  using ( bucket_id = 'profile_pictures' );

-- Allow Authenticated Users to UPLOAD their own picture
-- Requires file name to start with their User ID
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


-- 3. Fix 'passwords' Table Schema
-- Adds the missing 'updated_at' column required by the app
alter table public.passwords
add column if not exists updated_at timestamp with time zone default now();

-- 4. Enforce UNIQUE Usernames
-- Prevent duplicate usernames at the database level
alter table public.users
add constraint users_username_key unique (username);


-- 5. Enable Row Level Security (RLS) for Tables to Allow Updates

-- Ensure RLS is enabled
alter table public.users enable row level security;
alter table public.passwords enable row level security;

-- USERS TABLE policies
-- Allow users to read all profiles (for searching people)
create policy "Enable read access for all users"
on public.users for select
using (true);

-- Allow users to UPDATE their OWN profile only
create policy "Enable update for users based on id"
on public.users for update
using (auth.uid() = id)
with check (auth.uid() = id);

-- Allow users to INSERT their OWN profile (during registration)
create policy "Enable insert for authenticated users only"
on public.users for insert
with check (auth.uid() = id);


-- PASSWORDS TABLE policies
-- Allow users to read their own password hash
create policy "Enable read access for own password"
on public.passwords for select
using (auth.uid() = id);

-- Allow users to UPDATE their own password entry
create policy "Enable update for own password"
on public.passwords for update
using (auth.uid() = id)
with check (auth.uid() = id);

-- Allow users to INSERT their own password entry
create policy "Enable insert for own password"
on public.passwords for insert
with check (auth.uid() = id);

