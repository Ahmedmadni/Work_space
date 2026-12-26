-- Disposable fixture; run only after actual predecessors and the historical Phase 22 migration.
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-000000000014','planning@example.invalid');
insert into public.projects(id,name,created_by) values
 ('planning-populated','Planning populated','00000000-0000-0000-0000-000000000014'),
 ('planning-empty','Planning empty','00000000-0000-0000-0000-000000000014');
insert into public.project_members(project_id,user_id,role) values
 ('planning-populated','00000000-0000-0000-0000-000000000014','owner'),
 ('planning-empty','00000000-0000-0000-0000-000000000014','owner')
 on conflict(project_id,user_id) do nothing;
insert into public.boards(id,project_id,name,created_by) values
 ('planning-board','planning-populated','Planning board','00000000-0000-0000-0000-000000000014');
insert into public.canvas_nodes(id,board_id,kind,title,status,progress,start_date,due_date) values
 ('planning-task','planning-board','task','Task A','in_progress',25,'2026-12-26','2026-12-30'),
 ('planning-milestone','planning-board','milestone','Milestone B','planned',0,null,'2026-12-31'),
 ('planning-note','planning-board','note','Non-schedule note','idea',0,null,null);
insert into public.project_node_planning(project_id,board_id,node_id,effort_hours,updated_by)
values ('planning-populated','planning-board','planning-task',7.5,'00000000-0000-0000-0000-000000000014');
insert into public.canvas_node_assignments(node_id,board_id,assignee_user_id,updated_by)
values ('planning-task','planning-board','00000000-0000-0000-0000-000000000014','00000000-0000-0000-0000-000000000014');
insert into public.project_member_capacity(project_id,user_id,weekly_capacity_hours)
values ('planning-populated','00000000-0000-0000-0000-000000000014',32);
insert into public.canvas_edges(id,board_id,source_node_id,target_node_id,kind)
values ('planning-link','planning-board','planning-task','planning-milestone','dependency');

set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000014',false);
do $$
declare
  payload jsonb;
  baseline_id uuid;
  task jsonb;
  milestone jsonb;
begin
  -- CASE null branch: the key must exist and hold JSON null.
  payload := public.list_project_planning_data('planning-populated');
  if (payload->'latest_baseline') is distinct from 'null'::jsonb
    or (payload->'baselines') is distinct from '[]'::jsonb then
    raise exception 'Expected null latest baseline and empty baseline list: %', payload;
  end if;
  if jsonb_array_length(payload->'effort') is distinct from 1
    or jsonb_array_length(payload->'capacity') is distinct from 1
    or jsonb_array_length(payload->'dependencies') is distinct from 1 then
    raise exception 'Planning arrays missing: %', payload;
  end if;
  raise notice 'PASS: no baseline (JSON null), existing planning arrays intact';

  -- CASE non-null branch: call the actual baseline creation and listing entry points.
  baseline_id := public.create_project_schedule_baseline('planning-populated','Review baseline');
  payload := public.list_project_planning_data('planning-populated');
  if (payload#>>'{latest_baseline,id}') is distinct from baseline_id::text
    or (payload#>>'{latest_baseline,name}') is distinct from 'Review baseline'
    or jsonb_array_length(payload#>'{latest_baseline,items}') is distinct from 2
    or jsonb_array_length(payload->'baselines') is distinct from 1
    or (payload#>>'{baselines,0,item_count}')::int is distinct from 2
    or (payload#>>'{baselines,0,created_by}') is distinct from '00000000-0000-0000-0000-000000000014' then
    raise exception 'Incorrect baseline object/count: %', payload;
  end if;
  select v into task from jsonb_array_elements(payload#>'{latest_baseline,items}') v where v->>'node_id'='planning-task';
  select v into milestone from jsonb_array_elements(payload#>'{latest_baseline,items}') v where v->>'node_id'='planning-milestone';
  if task is null or milestone is null
    or task->>'title' is distinct from 'Task A'
    or task->>'kind' is distinct from 'task'
    or task->>'start_date' is distinct from '2026-12-26'
    or task->>'due_date' is distinct from '2026-12-30'
    or task->>'status' is distinct from 'in_progress'
    or (task->>'progress')::int is distinct from 25
    or (task->>'effort_hours')::numeric is distinct from 7.5
    or task->>'assignee_user_id' is distinct from '00000000-0000-0000-0000-000000000014'
    or milestone->>'kind' is distinct from 'milestone'
    or milestone->>'due_date' is distinct from '2026-12-31' then
    raise exception 'Incorrect task/milestone snapshot: %', payload;
  end if;
  raise notice 'PASS: populated baseline, task and milestone fields preserved; non-schedule note excluded';

  -- CASE non-null with no items must return [] rather than null.
  baseline_id := public.create_project_schedule_baseline('planning-empty','Empty baseline');
  payload := public.list_project_planning_data('planning-empty');
  if (payload#>>'{latest_baseline,id}') is distinct from baseline_id::text
    or (payload#>'{latest_baseline,items}') is distinct from '[]'::jsonb
    or (payload#>>'{baselines,0,item_count}')::int is distinct from 0 then
    raise exception 'Incorrect empty baseline: %', payload;
  end if;
  raise notice 'PASS: empty baseline returns an empty items array';
end $$;
reset role;
select 'PASS: 3 planning baseline cases' as result;
