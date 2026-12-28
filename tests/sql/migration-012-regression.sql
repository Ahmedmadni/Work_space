-- Execute after actual 012, including after a repeat application.
do $$
declare
  mismatches integer;
begin
  select count(*) into mismatches
  from (
    (select row from migration012_probe.legacy_rules
     except select to_jsonb(r)-'last_tested_at'-'last_test_summary'
     from public.project_automation_rules r where project_id='phase19-probe')
    union all
    (select to_jsonb(r)-'last_tested_at'-'last_test_summary'
     from public.project_automation_rules r where project_id='phase19-probe'
     except select row from migration012_probe.legacy_rules)
  ) d;
  if mismatches <> 0 then raise exception 'Legacy rules changed: %', mismatches; end if;

  select count(*) into mismatches
  from (
    (select row from migration012_probe.legacy_runs
     except select to_jsonb(r)-'attempt_count'-'max_attempts'-'next_retry_at'-'last_attempt_at'
     from public.project_automation_runs r where project_id='phase19-probe')
    union all
    (select to_jsonb(r)-'attempt_count'-'max_attempts'-'next_retry_at'-'last_attempt_at'
     from public.project_automation_runs r where project_id='phase19-probe'
     except select row from migration012_probe.legacy_runs)
  ) d;
  if mismatches <> 0 then raise exception 'Legacy run history changed: %', mismatches; end if;

  if exists (
    select 1 from migration012_probe.legacy_functions old
    left join pg_proc p on p.proname=old.proname
      and p.oid in ('public.list_project_automation_rules(text)'::regprocedure,'public.list_project_automation_runs(text,integer)'::regprocedure)
    where p.oid is null or
      (p.proacl,p.prosecdef,p.provolatile,p.proconfig,p.proowner)
      is distinct from (old.proacl,old.prosecdef,old.provolatile,old.proconfig,old.proowner)
  ) then raise exception 'RPC privilege/ownership/security attributes changed'; end if;

  if not exists (select 1 from public.project_automation_runs
    where id='00000000-0000-0000-0000-000000000013'
    and attempt_count=1 and max_attempts=3 and next_retry_at is null
    and last_attempt_at is not null) then raise exception 'Run defaults incorrect'; end if;

  -- A repeat migration must retain the already upgraded RPC objects.
  if to_regclass('migration012_probe.upgraded_oids') is null then
    create table migration012_probe.upgraded_oids as
      select proname,oid from pg_proc where oid in ('public.list_project_automation_rules(text)'::regprocedure,'public.list_project_automation_runs(text,integer)'::regprocedure);
  else
    if exists (select 1 from migration012_probe.upgraded_oids old
      where not exists (select 1 from pg_proc p where p.oid=old.oid and p.proname=old.proname))
    then raise exception 'Already-upgraded function was unnecessarily replaced'; end if;
  end if;
end $$;

set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000012',false);
do $$
declare
  rules jsonb;
  runs jsonb;
begin
  select jsonb_agg(to_jsonb(r)) into rules from public.list_project_automation_rules('phase19-probe') r;
  select jsonb_agg(to_jsonb(r)) into runs from public.list_project_automation_runs('phase19-probe',40) r;
  if jsonb_array_length(rules) is distinct from 5 or not (rules->0 ?& array['last_tested_at','last_test_summary']) then
    raise exception 'Phase 19 rule list contract failed';
  end if;
  if jsonb_array_length(runs) is distinct from 1 or not (runs->0 ?& array['attempt_count','max_attempts','next_retry_at','last_attempt_at'])
     or (runs->0->>'attempt_count')::integer is distinct from 1 or (runs->0->>'max_attempts')::integer is distinct from 3 then
    raise exception 'Phase 19 run history contract failed';
  end if;
end $$;
reset role;
select 'PASS: five rules, one run, both expanded RPC results, legacy row equality and unchanged function grants/settings' as result;
