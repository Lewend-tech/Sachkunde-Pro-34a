-- Run once in a new Supabase project. Disable public signups in Auth settings.
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade,name text not null,role text not null default 'employee' check(role in ('admin','employee')));
create table public.shifts(id uuid primary key default gen_random_uuid(),employee_id uuid not null references public.profiles(id) on delete cascade,location text not null,shift_date date not null,kind text not null check(kind in ('day','night','free')),start_time time not null,end_time time not null,confirmed boolean not null default false,unique(employee_id,shift_date));
alter table public.profiles enable row level security;
alter table public.shifts enable row level security;
create function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.profiles where id=auth.uid() and role='admin')$$;
revoke all on function public.is_admin() from public; grant execute on function public.is_admin() to authenticated;
create policy profile_read on public.profiles for select to authenticated using(id=auth.uid() or public.is_admin());
create policy shift_read on public.shifts for select to authenticated using(employee_id=auth.uid() or public.is_admin());
create policy shift_insert on public.shifts for insert to authenticated with check(public.is_admin());
create policy shift_update on public.shifts for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy shift_delete on public.shifts for delete to authenticated using(public.is_admin());
create function public.confirm_shift(shift_id uuid) returns void language plpgsql security definer set search_path='' as $$begin update public.shifts set confirmed=true where id=shift_id and employee_id=auth.uid(); if not found then raise exception 'Shift not found'; end if; end$$;
revoke all on function public.confirm_shift(uuid) from public; grant execute on function public.confirm_shift(uuid) to authenticated;
