-- Loaded after the real Phase 37 migration, on a disposable database only.
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-000000000001','manager@example.invalid'),
 ('00000000-0000-0000-0000-000000000002','owner@example.invalid'),
 ('00000000-0000-0000-0000-000000000003','attendee@example.invalid'),
 ('00000000-0000-0000-0000-000000000004','outsider@example.invalid');

insert into public.executive_strategy_meetings(id,title,meeting_date,status,created_by)
values ('10000000-0000-0000-0000-000000000001','Completed meeting',current_date,'completed',
 '00000000-0000-0000-0000-000000000001');
insert into public.executive_meeting_attendees(meeting_id,user_id,display_name) values
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002','Owner'),
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000003','Attendee');
insert into public.executive_meeting_action_items(id,meeting_id,title,owner_user_id) values
 ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','Unassigned',null),
 ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','Assigned',
 '00000000-0000-0000-0000-000000000002');

set role authenticated;
do $$
declare
  unassigned constant uuid := '20000000-0000-0000-0000-000000000001';
  assigned constant uuid := '20000000-0000-0000-0000-000000000002';
  who text;
  target uuid;
  actual jsonb;
begin
  -- A visible meeting does not grant update permission; nor does an absent owner.
  foreach who in array array[
    '00000000-0000-0000-0000-000000000003',
    '00000000-0000-0000-0000-000000000004',
    ''
  ] loop
    perform set_config('request.jwt.claim.sub', who, true);
    foreach target in array array[unassigned,assigned] loop
      begin
        perform public.update_executive_meeting_action_item(target,1,'done');
        raise exception 'Unauthorized update succeeded: % / %', who, target;
      exception when sqlstate '42501' then
        if sqlerrm <> 'EXECUTIVE_MEETING_ACTION_UPDATE_DENIED' then raise; end if;
      end;
    end loop;
  end loop;

  perform set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',true);
  select a->'can_update' into actual
  from jsonb_array_elements(public.list_executive_strategy_meetings()->'meetings') m
  cross join lateral jsonb_array_elements(m->'action_items') a
  where a->>'id'=unassigned::text;
  if actual is distinct from 'false'::jsonb then
    raise exception 'Unassigned can_update must be JSON false, got %', actual;
  end if;

  perform set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
  actual := public.update_executive_meeting_action_item(assigned,1,'done');
  if actual->>'status' <> 'done' or (actual->>'version')::int <> 2 then
    raise exception 'Assigned owner could not update: %', actual;
  end if;
  begin
    perform public.update_executive_meeting_action_item(unassigned,1,'done');
    raise exception 'Owner of another action was allowed';
  exception when sqlstate '42501' then
    if sqlerrm <> 'EXECUTIVE_MEETING_ACTION_UPDATE_DENIED' then raise; end if;
  end;
  perform set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
  actual := public.update_executive_meeting_action_item(unassigned,1,'done');
  if actual->>'status' <> 'done' or (actual->>'version')::int <> 2 then
    raise exception 'Meeting manager could not update: %', actual;
  end if;
  begin
    perform public.update_executive_meeting_action_item(unassigned,1,'open');
    raise exception 'Stale update was allowed';
  exception when sqlstate '40001' then
    if sqlerrm <> 'EXECUTIVE_MEETING_ACTION_VERSION_MISMATCH' then raise; end if;
  end;
end $$;
reset role;

do $$ begin
  if (select count(*) from public.executive_meeting_action_items
      where status='done' and version=2 and completed_at is not null) <> 2 then
    raise exception 'Unexpected persisted status/version or completion timestamp';
  end if;
end $$;
