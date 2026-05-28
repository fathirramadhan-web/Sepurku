-- ============================================================
-- Sepurku Supabase Schema v1
-- Jalankan ini di Supabase Dashboard > SQL Editor > New Query > Run
-- ============================================================

-- Extensions yang dibutuhkan
create extension if not exists "uuid-ossp";

-- ============================================================
-- HELPER: Cek apakah user adalah admin (dibuat lebih dulu karena
-- dipakai oleh RLS policy di bawah).
-- ============================================================
create or replace function is_admin()
returns boolean
set search_path = public
as $$
begin
    return exists (
        select 1 from auth.users u
        where u.id = auth.uid()
        and u.raw_user_meta_data->>'role' = 'admin'
    );
end;
$$ language plpgsql stable security definer;

-- ============================================================
-- USERS: Supabase Auth handles auth.users. Kita tambahkan profil.
-- ============================================================
create table profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    username text unique not null,
    display_name text,
    created_at timestamptz default now(),
    updated_at timestamptz default now()
);

create or replace function handle_new_user()
returns trigger
set search_path = public
as $$
declare
    base_username text := coalesce(
        nullif(new.raw_user_meta_data->>'username', ''),
        'user_' || left(new.id::text, 8)
    );
    final_username text := base_username;
begin
    if exists (select 1 from public.profiles where username = base_username) then
        final_username := base_username || '_' || left(new.id::text, 4);
    end if;
    insert into public.profiles (id, username, display_name)
    values (
        new.id,
        final_username,
        coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1))
    )
    on conflict (id) do nothing;
    return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure handle_new_user();

-- ============================================================
-- FAVORITES: Stasiun favorit user.
-- ============================================================
create table favorites (
    id uuid default uuid_generate_v4() primary key,
    user_id uuid not null references auth.users(id) on delete cascade,
    station_code text not null,
    station_name text not null,
    region text not null default 'jawa',
    created_at timestamptz default now(),
    unique(user_id, station_code)
);

create index idx_favorites_user_id on favorites(user_id);
create index idx_favorites_station_code on favorites(station_code);

-- ============================================================
-- TRIP_HISTORY: Riwayat pencarian perjalanan (opsional).
-- ============================================================
create table trip_history (
    id uuid default uuid_generate_v4() primary key,
    user_id uuid not null references auth.users(id) on delete cascade,
    from_station text not null,
    to_station text not null,
    service_id text,
    departure_time text,
    arrival_time text,
    created_at timestamptz default now()
);

create index idx_trip_history_user_id on trip_history(user_id);
create index idx_trip_history_created_at on trip_history(created_at desc);

-- ============================================================
-- FORUM: Thread diskusi komunitas.
-- ============================================================
create table forum_threads (
    id uuid default uuid_generate_v4() primary key,
    author_id uuid not null references auth.users(id) on delete cascade,
    title text not null check (char_length(title) >= 3 and char_length(title) <= 200),
    body text not null check (char_length(body) >= 10),
    station_code text,
    is_pinned boolean default false,
    is_locked boolean default false,
    reply_count int default 0,
    created_at timestamptz default now(),
    updated_at timestamptz default now()
);

create index idx_forum_threads_author_id on forum_threads(author_id);
create index idx_forum_threads_created_at on forum_threads(created_at desc);
create index idx_forum_threads_is_pinned on forum_threads(is_pinned, created_at desc);
create index idx_forum_threads_station_code on forum_threads(station_code) where station_code is not null;

-- ============================================================
-- FORUM_REPLIES: Balasan di dalam thread.
-- ============================================================
create table forum_replies (
    id uuid default uuid_generate_v4() primary key,
    thread_id uuid not null references forum_threads(id) on delete cascade,
    author_id uuid not null references auth.users(id) on delete cascade,
    body text not null check (char_length(body) >= 1 and char_length(body) <= 5000),
    created_at timestamptz default now(),
    updated_at timestamptz default now()
);

create index idx_forum_replies_thread_id on forum_replies(thread_id, created_at asc);
create index idx_forum_replies_author_id on forum_replies(author_id);

-- Trigger update reply_count di forum_threads.
create or replace function update_thread_reply_count()
returns trigger
set search_path = public
as $$
declare
    target_thread_id uuid := coalesce(new.thread_id, old.thread_id);
begin
    update forum_threads
    set reply_count = (
        select count(*) from forum_replies where thread_id = target_thread_id
    )
    where id = target_thread_id;
    return coalesce(new, old);
end;
$$ language plpgsql;

create trigger on_reply_created
after insert on forum_replies
for each row execute procedure update_thread_reply_count();

create trigger on_reply_deleted
after delete on forum_replies
for each row execute procedure update_thread_reply_count();

-- ============================================================
-- REPORTS: Laporan bug / masalah dari pengguna.
-- ============================================================
create table reports (
    id uuid default uuid_generate_v4() primary key,
    reporter_id uuid references auth.users(id) on delete set null,
    station_code text,
    train_service_id text,
    category text not null check (category in ('schedule', 'service', 'amenity', 'other')),
    severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
    description text not null check (char_length(description) >= 10),
    status text default 'open' check (status in ('open', 'in_progress', 'resolved', 'closed')),
    created_at timestamptz default now(),
    resolved_at timestamptz,
    resolved_by uuid references auth.users(id)
);

create index idx_reports_reporter_id on reports(reporter_id);
create index idx_reports_station_code on reports(station_code) where station_code is not null;
create index idx_reports_status on reports(status, created_at desc);
create index idx_reports_category on reports(category);

-- ============================================================
-- SCHEDULES: Cache jadwal kereta (opsional, untuk update offline).
-- ============================================================
create table schedules (
    id uuid default uuid_generate_v4() primary key,
    service_id text not null,
    service_name text not null,
    from_station text not null,
    to_station text not null,
    departure text not null,
    arrival text not null,
    tier text not null default 'A',
    region text not null default 'jawa',
    classes text[] default '{}',
    status text not null default 'ok' check (status in ('ok', 'approx', 'review')),
    schedule_available boolean not null default false,
    valid_from date not null default '2026-12-01',
    updated_at timestamptz default now(),
    unique(service_id, from_station, to_station, departure, valid_from)
);

create index idx_schedules_service_id on schedules(service_id);
create index idx_schedules_from_to on schedules(from_station, to_station);
create index idx_schedules_valid_from on schedules(valid_from);
create index idx_schedules_region on schedules(region);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================

-- profiles: HANYA pemilik yang bisa lihat baris lengkap (termasuk email via auth).
-- Data publik (username, display_name) diekspos lewat view `public_profiles`.
alter table profiles enable row level security;
create policy "profiles_select_own" on profiles for select using (auth.uid() = id);
create policy "profiles_update_own" on profiles for update using (auth.uid() = id);

-- View aman: hanya kolom yang boleh dilihat publik, tanpa email/id sensitif.
create or replace view public_profiles as
select id, username, display_name from profiles;
grant select on public_profiles to anon, authenticated;

-- favorites: hanya pemilik
alter table favorites enable row level security;
create policy "favorites_select_own" on favorites for select using (auth.uid() = user_id);
create policy "favorites_insert_own" on favorites for insert with check (auth.uid() = user_id);
create policy "favorites_update_own" on favorites for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "favorites_delete_own" on favorites for delete using (auth.uid() = user_id);

-- trip_history: hanya pemilik
alter table trip_history enable row level security;
create policy "trip_history_select_own" on trip_history for select using (auth.uid() = user_id);
create policy "trip_history_insert_own" on trip_history for insert with check (auth.uid() = user_id);
create policy "trip_history_delete_own" on trip_history for delete using (auth.uid() = user_id);

-- forum_threads: semua bisa baca, hanya penulis bisa edit/delete
alter table forum_threads enable row level security;
create policy "forum_threads_select_all" on forum_threads for select using (true);
create policy "forum_threads_insert_auth" on forum_threads for insert with check (auth.uid() = author_id);
create policy "forum_threads_update_own" on forum_threads for update using (auth.uid() = author_id or is_admin());
create policy "forum_threads_delete_own" on forum_threads for delete using (auth.uid() = author_id or is_admin());

-- forum_replies: semua bisa baca, hanya penulis bisa edit/delete
alter table forum_replies enable row level security;
create policy "forum_replies_select_all" on forum_replies for select using (true);
create policy "forum_replies_insert_auth" on forum_replies for insert with check (auth.uid() = author_id);
create policy "forum_replies_update_own" on forum_replies for update using (auth.uid() = author_id);
create policy "forum_replies_delete_own" on forum_replies for delete using (auth.uid() = author_id or is_admin());

-- reports: HANYA pemilik laporan yang bisa baca deskripsi penuh.
-- Admin bisa baca semua. Anon/auth non-pemilik hanya melihat ringkasan
-- (tanpa description) lewat view reports_summary.
alter table reports enable row level security;
create policy "reports_select_own_or_admin" on reports for select using (
    auth.uid() = reporter_id or is_admin()
);
create policy "reports_insert_auth" on reports for insert with check (
    auth.uid() = reporter_id
);
create policy "reports_update_admin" on reports for update using (is_admin());

-- View ringkasan laporan (aman untuk publik, tanpa description).
create or replace view reports_summary as
select id, station_code, train_service_id, category, severity, status, created_at
from reports;
grant select on reports_summary to anon, authenticated;

-- schedules: read-only untuk semua yang sudah auth (anon juga boleh)
alter table schedules enable row level security;
create policy "schedules_select_all" on schedules for select using (true);
create policy "schedules_insert_service_role" on schedules for insert with check (is_admin());

-- ============================================================
-- STORAGE BUCKETS
-- ============================================================
-- Untuk upload gambar laporan (screenshots) & avatar user.

insert into storage.buckets (id, name, public)
values ('reports', 'reports', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Storage RLS untuk bucket "avatars" (satu folder per user).
create policy "avatars_select_all" on storage.objects for select using (bucket_id = 'avatars');
create policy "avatars_insert_own" on storage.objects for insert with check (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
);

-- ============================================================
-- SEED: Contoh data awal (opsional, hapus di production)
-- ============================================================
-- insert into schedules (service_id, service_name, from_station, to_station, departure, arrival, tier, region)
-- values
--   ('cakrabuana', 'Cakrabuana', 'GMR', 'PWT', '00:05', '05:00', 'A', 'jawa'),
--   ('taksaka', 'Taksaka', 'GMR', 'BD', '07:00', '11:21', 'A', 'jawa');
