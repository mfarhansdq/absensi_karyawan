-- ===== TABEL =====
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz default now()
);
create table public.office_settings (
  id int primary key default 1 check (id = 1),
  office_lat double precision not null default -6.175392,
  office_lng double precision not null default 106.827153,
  radius_m int not null default 100,
  work_start time not null default '08:00',
  work_end time not null default '17:00',
  late_tolerance_min int not null default 0
);
insert into public.office_settings (id) values (1) on conflict do nothing;

create table public.attendances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  work_date date not null,
  check_in timestamptz, check_in_lat double precision, check_in_lng double precision, check_in_photo text,
  status text not null default 'Tepat Waktu',
  late_minutes int not null default 0,
  check_out timestamptz, check_out_lat double precision, check_out_lng double precision, check_out_photo text,
  unique (user_id, work_date)
);
create table public.leaves (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null check (type in ('Izin','Cuti')),
  start_date date not null, end_date date not null,
  reason text not null, proof_path text,
  status text not null default 'Pending' check (status in ('Pending','Disetujui','Ditolak')),
  created_at timestamptz default now(),
  check (end_date >= start_date)
);

-- ===== TRIGGER: profil otomatis saat register (role selalu 'user') =====
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), new.email, 'user');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ===== HELPER =====
create or replace function public.is_admin() returns boolean
language sql security definer stable set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin') $$;

create or replace function public.haversine(lat1 double precision, lng1 double precision, lat2 double precision, lng2 double precision)
returns double precision language sql immutable as $$
  select 2 * 6371000 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2))) $$;

-- ===== RPC ABSEN (waktu & validasi dihitung di SERVER, zona Asia/Jakarta) =====
create or replace function public.clock_in(p_lat double precision, p_lng double precision, p_photo text)
returns attendances language plpgsql security definer set search_path = public as $$
declare s office_settings; d double precision; t date; nowt time; late int; r attendances;
begin
  select * into s from office_settings where id = 1;
  d := haversine(p_lat, p_lng, s.office_lat, s.office_lng);
  if d > s.radius_m then raise exception 'Di luar radius kantor (% m)', round(d); end if;
  t := (now() at time zone 'Asia/Jakarta')::date;
  nowt := (now() at time zone 'Asia/Jakarta')::time;
  if exists (select 1 from attendances where user_id = auth.uid() and work_date = t) then
    raise exception 'Anda sudah absen masuk hari ini'; end if;
  late := floor(extract(epoch from (nowt - s.work_start)) / 60)::int;
  if late <= s.late_tolerance_min then late := 0; end if;
  insert into attendances (user_id, work_date, check_in, check_in_lat, check_in_lng, check_in_photo, status, late_minutes)
  values (auth.uid(), t, now(), p_lat, p_lng, p_photo, case when late > 0 then 'Terlambat' else 'Tepat Waktu' end, late)
  returning * into r;
  return r;
end $$;

create or replace function public.clock_out(p_lat double precision, p_lng double precision, p_photo text)
returns attendances language plpgsql security definer set search_path = public as $$
declare s office_settings; d double precision; r attendances;
begin
  select * into s from office_settings where id = 1;
  d := haversine(p_lat, p_lng, s.office_lat, s.office_lng);
  if d > s.radius_m then raise exception 'Di luar radius kantor (% m)', round(d); end if;
  select * into r from attendances where user_id = auth.uid() and work_date = (now() at time zone 'Asia/Jakarta')::date;
  if r.id is null then raise exception 'Anda belum absen masuk hari ini'; end if;
  if r.check_out is not null then raise exception 'Anda sudah absen pulang hari ini'; end if;
  update attendances set check_out = now(), check_out_lat = p_lat, check_out_lng = p_lng, check_out_photo = p_photo
  where id = r.id returning * into r;
  return r;
end $$;

-- ===== RLS =====
alter table profiles enable row level security;
alter table office_settings enable row level security;
alter table attendances enable row level security;
alter table leaves enable row level security;

create policy "profiles_select" on profiles for select using (id = auth.uid() or is_admin());
create policy "profiles_admin_update" on profiles for update using (is_admin());
create policy "settings_select" on office_settings for select to authenticated using (true);
create policy "settings_admin_update" on office_settings for update using (is_admin());
-- attendances: hanya baca (insert/update lewat RPC security definer)
create policy "att_select" on attendances for select using (user_id = auth.uid() or is_admin());
create policy "leaves_select" on leaves for select using (user_id = auth.uid() or is_admin());
create policy "leaves_insert" on leaves for insert with check (user_id = auth.uid() and status = 'Pending');
create policy "leaves_admin_update" on leaves for update using (is_admin());

-- ===== STORAGE =====
insert into storage.buckets (id, name, public) values ('attendance', 'attendance', true) on conflict do nothing;
create policy "upload_own_folder" on storage.objects for insert to authenticated
  with check (bucket_id = 'attendance' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "read_attendance" on storage.objects for select using (bucket_id = 'attendance');

-- ===== JADIKAN ADMIN (jalankan setelah akun terdaftar) =====
-- update public.profiles set role = 'admin' where email = 'admin@perusahaan.com';
