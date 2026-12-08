-- DENFLIX — Schema PostgreSQL, RLS e Funções Seguras no Supabase
-- Execute este script completo no SQL Editor do seu projeto Supabase.

create extension if not exists pgcrypto;

-- 1. Tabela de avaliações (1 avaliação ativa por usuário autenticado)
create table if not exists public.user_ratings (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    rating text not null check (rating in ('like', 'dislike')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint user_ratings_user_id_unique unique (user_id)
);

create index if not exists idx_user_ratings_updated_at
    on public.user_ratings (updated_at desc);

-- Garante integridade de created_at e updated_at no servidor
create or replace function public.handle_user_rating_timestamps()
returns trigger
language plpgsql
as $$
begin
    if tg_op = 'INSERT' then
        new.created_at := now();
        new.updated_at := now();
    elsif tg_op = 'UPDATE' then
        new.user_id := old.user_id;
        new.created_at := old.created_at;
        new.updated_at := now();
    end if;
    return new;
end;
$$;

drop trigger if exists trg_user_ratings_timestamps on public.user_ratings;
create trigger trg_user_ratings_timestamps
before insert or update on public.user_ratings
for each row execute function public.handle_user_rating_timestamps();

-- Row Level Security (RLS) em user_ratings
alter table public.user_ratings enable row level security;

drop policy if exists "Users can view their own rating" on public.user_ratings;
create policy "Users can view their own rating"
    on public.user_ratings
    for select
    to authenticated
    using (auth.uid() = user_id);

drop policy if exists "Users can insert their own rating" on public.user_ratings;
create policy "Users can insert their own rating"
    on public.user_ratings
    for insert
    to authenticated
    with check (auth.uid() = user_id);

drop policy if exists "Users can update their own rating" on public.user_ratings;
create policy "Users can update their own rating"
    on public.user_ratings
    for update
    to authenticated
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

-- 2. Tabela protegida de administradores autorizados (gerenciada somente via SQL / service_role)
create table if not exists public.admin_users (
    user_id uuid primary key references auth.users(id) on delete cascade,
    created_at timestamptz not null default now(),
    note text
);

alter table public.admin_users enable row level security;
-- Nenhuma política é criada para anon/authenticated em admin_users (negação total por padrão).

-- 3. Verificação administrativa no servidor (PostgreSQL)
create or replace function public.is_denflix_admin()
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
    select auth.uid() is not null and (
        exists (
            select 1
            from public.admin_users au
            where au.user_id = auth.uid()
        )
        or coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false)
    );
$$;

revoke all on function public.is_denflix_admin() from public, anon, authenticated;

create or replace function public.is_current_user_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select public.is_denflix_admin();
$$;

revoke all on function public.is_current_user_admin() from public, anon;
grant execute on function public.is_current_user_admin() to authenticated;

-- 4. RPC segura com estatísticas agregadas do Painel Administrativo
create or replace function public.get_admin_dashboard_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, auth
as $$
declare
    v_total_users bigint;
    v_likes bigint;
    v_dislikes bigint;
    v_total_ratings bigint;
    v_approval double precision;
begin
    if not public.is_denflix_admin() then
        raise exception 'Acesso negado: administrador não autorizado.' using errcode = '42501';
    end if;

    select count(*) into v_total_users from auth.users;

    select
        count(*) filter (where rating = 'like'),
        count(*) filter (where rating = 'dislike'),
        count(*)
    into v_likes, v_dislikes, v_total_ratings
    from public.user_ratings;

    if v_total_ratings > 0 then
        v_approval := round((v_likes::numeric / v_total_ratings::numeric) * 100.0, 1)::double precision;
    else
        v_approval := 0.0;
    end if;

    return jsonb_build_object(
        'total_users', v_total_users,
        'likes_count', v_likes,
        'dislikes_count', v_dislikes,
        'total_ratings', v_total_ratings,
        'approval_percentage', v_approval
    );
end;
$$;

revoke all on function public.get_admin_dashboard_summary() from public, anon;
grant execute on function public.get_admin_dashboard_summary() to authenticated;

-- 5. RPC segura com histórico completo de avaliações para o administrador
create or replace function public.get_admin_ratings_history(limit_count integer default 100)
returns table (
    id uuid,
    user_id uuid,
    user_email text,
    rating text,
    created_at timestamptz,
    updated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, auth
as $$
begin
    if not public.is_denflix_admin() then
        raise exception 'Acesso negado: administrador não autorizado.' using errcode = '42501';
    end if;

    return query
    select
        r.id,
        r.user_id,
        coalesce(u.email, 'Usuário ' || left(r.user_id::text, 8))::text as user_email,
        r.rating,
        r.created_at,
        r.updated_at
    from public.user_ratings r
    left join auth.users u on u.id = r.user_id
    order by r.updated_at desc
    limit least(greatest(coalesce(limit_count, 100), 1), 500);
end;
$$;

revoke all on function public.get_admin_ratings_history(integer) from public, anon;
grant execute on function public.get_admin_ratings_history(integer) to authenticated;

-- 6. Para conceder acesso administrativo a um usuário já cadastrado, execute no SQL Editor:
-- insert into public.admin_users (user_id, note)
-- select id, 'Administrador principal DENFLIX'
-- from auth.users
-- where lower(email) = lower('EMAIL_DO_ADMIN_AQUI')
-- on conflict (user_id) do nothing;
