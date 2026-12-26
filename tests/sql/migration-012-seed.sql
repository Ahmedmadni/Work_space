-- Run on disposable PostgreSQL after the unmodified predecessor 011.
insert into auth.users(id,email) values ('00000000-0000-0000-0000-000000000012','phase19@example.invalid');
insert into public.projects(id,name,created_by) values ('phase19-probe','Phase 19 migration probe','00000000-0000-0000-0000-000000000012');
insert into public.project_members(project_id,user_id,role)
values ('phase19-probe','00000000-0000-0000-0000-000000000012','owner')
on conflict(project_id,user_id) do nothing;
insert into public.project_automation_runs(id,rule_id,project_id,event_key,status,trigger_payload,result)
select '00000000-0000-0000-0000-000000000013',id,project_id,'phase19-probe-history','failed','{"probe":true}','{"legacy":true}'
from public.project_automation_rules where project_id='phase19-probe' and kind='blocked_notify_managers';

-- Store exact legacy rows and function privileges separately from the app.
create schema migration012_probe;
create table migration012_probe.legacy_rules as select to_jsonb(r) as row from public.project_automation_rules r where project_id='phase19-probe';
create table migration012_probe.legacy_runs as select to_jsonb(r) as row from public.project_automation_runs r where project_id='phase19-probe';
create table migration012_probe.legacy_functions as
select p.proname, p.proacl, p.prosecdef, p.provolatile, p.proconfig, p.proowner
from pg_proc p where p.oid in ('public.list_project_automation_rules(text)'::regprocedure,'public.list_project_automation_runs(text,integer)'::regprocedure);
do $$ begin
 if (select count(*) from migration012_probe.legacy_rules) <> 5 or (select count(*) from migration012_probe.legacy_runs) <> 1 then
   raise exception 'Wrong predecessor fixture cardinality';
 end if;
end $$;
select proname, pg_get_function_result(oid) from pg_proc where oid in ('public.list_project_automation_rules(text)'::regprocedure,'public.list_project_automation_runs(text,integer)'::regprocedure);
