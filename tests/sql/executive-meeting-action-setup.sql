-- Focused disposable database fixture for the actual Phase 37 migration.
-- These are minimal predecessor-schema objects, not production data or credentials.
create role anon;
create role authenticated;
create schema auth;
create table auth.users (id uuid primary key, email text);
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
create table public.projectflow_schema_versions (
  version int primary key, label text, applied_at timestamptz default now()
);
create table public.profiles (id uuid primary key, full_name text);
create table public.projects (id text primary key, name text, created_by uuid);
create table public.project_members (project_id text, user_id uuid, role text);
create table public.project_decisions (id uuid primary key);
create table public.portfolio_objectives (
  id uuid primary key, title text, created_by uuid, owner_user_id uuid
);
create table public.objective_project_links (objective_id uuid, project_id text);
create table public.project_activity (
  project_id text, actor_user_id uuid, action text, entity_type text, entity_id text, metadata jsonb
);
create function public.can_access_project(p_project_id text) returns boolean
language sql stable as $$
  select exists (
    select 1 from public.projects p where p.id = p_project_id
    and (p.created_by = auth.uid() or exists (
      select 1 from public.project_members pm where pm.project_id = p.id and pm.user_id = auth.uid()
    ))
  )
$$;
create function public.projectflow_can_view_objective(uuid) returns boolean
language sql stable as $$ select false $$;
-- Audit call is stubbed, because the test is about permission and persisted action status.
create function public.projectflow_append_audit_event(
  text,text,text,text,text,jsonb,jsonb,jsonb
) returns void language plpgsql as $$ begin return; end $$;
