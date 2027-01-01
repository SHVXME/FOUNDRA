-- FOUNDRA starter schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'student' check (role in ('student','faculty','staff','admin')),
  department text,
  programme text,
  study_year text,
  campus_id text not null default 'main-campus',
  rep_balance integer not null default 0 check (rep_balance >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  campus_id text not null default 'main-campus',
  report_type text not null check (report_type in ('lost','found')),
  name text not null,
  category text not null,
  description text not null,
  location text not null,
  occurred_at timestamptz,
  color text,
  brand text,
  model text,
  distinguishing_details text,
  status text not null default 'open' check (status in ('open','claimed','returned','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.item_images (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  storage_path text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.claims (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  claimant_id uuid not null references auth.users(id) on delete cascade,
  private_proof text not null,
  request_message text,
  status text not null default 'pending' check (status in ('pending','accepted','rejected','disputed')),
  created_at timestamptz not null default now(),
  unique(item_id, claimant_id)
);

create table if not exists public.handover_records (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  claim_id uuid not null references public.claims(id) on delete cascade,
  finder_confirmed boolean not null default false,
  owner_confirmed boolean not null default false,
  completed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.reward_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id uuid references public.items(id) on delete set null,
  amount integer not null,
  reason text not null,
  created_at timestamptz not null default now(),
  unique(user_id,item_id,reason)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.admin_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid references auth.users(id),
  action text not null,
  target_type text not null,
  target_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists items_campus_status_idx on public.items(campus_id,status,created_at desc);
create index if not exists items_search_idx on public.items using gin (to_tsvector('english', coalesce(name,'') || ' ' || coalesce(description,'')));
create index if not exists claims_item_idx on public.claims(item_id,status);
create index if not exists notifications_user_idx on public.notifications(user_id,created_at desc);

-- RLS: public can browse basic item data; only verified signed-in users can report.
alter table public.profiles enable row level security;
alter table public.items enable row level security;
alter table public.item_images enable row level security;
alter table public.claims enable row level security;
alter table public.handover_records enable row level security;
alter table public.reward_transactions enable row level security;
alter table public.notifications enable row level security;
alter table public.admin_logs enable row level security;

create policy "Profiles visible to owner" on public.profiles for select using (auth.uid() = id);
create policy "Users update own profile" on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);
create policy "Public can browse open item listings" on public.items for select using (status in ('open','claimed','returned','closed'));
create policy "Signed-in users create reports" on public.items for insert to authenticated with check (auth.uid() = user_id);
create policy "Owners update own reports" on public.items for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Users see own claims" on public.claims for select to authenticated using (auth.uid() = claimant_id or exists(select 1 from public.items i where i.id=item_id and i.user_id=auth.uid()));
create policy "Users create own claims" on public.claims for insert to authenticated with check (auth.uid() = claimant_id);
create policy "Users see own reward history" on public.reward_transactions for select to authenticated using (auth.uid() = user_id);
create policy "Users see own notifications" on public.notifications for select to authenticated using (auth.uid() = user_id);
create policy "Users update own notifications" on public.notifications for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Create profile after account registration. Role always defaults to student; never trust client role input.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, full_name) values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''));
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Important production follow-up: implement a server-side claim decision + handover RPC.
-- Do not award REP from the browser. Grant rewards only after both parties confirm handover
-- or an authorized admin resolves the case. Add Storage policies before enabling uploads.

-- Two-sided handover verification and the Found Archive.
-- For a LOST report, the reporter is the owner and the accepted claimant is the finder.
-- For a FOUND report, the reporter is the finder and the accepted claimant is the owner.
create table if not exists public.found_archive (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null unique references public.items(id) on delete restrict,
  claim_id uuid not null unique references public.claims(id) on delete restrict,
  handover_id uuid not null unique references public.handover_records(id) on delete restrict,
  finder_confirmed_at timestamptz not null,
  owner_confirmed_at timestamptz not null,
  archived_at timestamptz not null default now(),
  item_name text,
  category text,
  campus_id text,
  report_type text,
  finder_user_id uuid references auth.users(id) on delete restrict,
  owner_user_id uuid references auth.users(id) on delete restrict
);
alter table public.found_archive add column if not exists item_name text;
alter table public.found_archive add column if not exists category text;
alter table public.found_archive add column if not exists campus_id text;
alter table public.found_archive add column if not exists report_type text;

create unique index if not exists handover_records_claim_unique on public.handover_records(claim_id);
create index if not exists found_archive_date_idx on public.found_archive(archived_at desc);
alter table public.found_archive enable row level security;
create policy "Public can view completed return archive" on public.found_archive
  for select using (true);

-- Keep returned reports out of active listings; expose only the safe archive snapshot.
drop policy if exists "Public can browse open item listings" on public.items;
create policy "Public can browse active item listings" on public.items
  for select using (status in ('open','claimed'));
create policy "Owners can view their own reports" on public.items
  for select to authenticated using (auth.uid() = user_id);

-- Item reporter accepts or rejects a claim. An accepted claim opens the handover record.
create or replace function public.review_item_claim(p_claim_id uuid, p_accept boolean)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_claim public.claims%rowtype;
  v_item public.items%rowtype;
  v_handover_id uuid;
begin
  select * into v_claim from public.claims where id = p_claim_id for update;
  if not found then raise exception 'Claim not found'; end if;
  select * into v_item from public.items where id = v_claim.item_id for update;
  if not found or v_item.user_id <> auth.uid() then
    raise exception 'Only the report creator can review this claim';
  end if;
  if v_claim.status <> 'pending' then raise exception 'This claim has already been reviewed'; end if;

  update public.claims
    set status = case when p_accept then 'accepted' else 'rejected' end
    where id = p_claim_id;

  if p_accept then
    insert into public.handover_records(item_id, claim_id)
      values (v_item.id, p_claim_id)
      on conflict (claim_id) do nothing;
    select id into v_handover_id from public.handover_records where claim_id = p_claim_id;
    return v_handover_id;
  end if;
  return null;
end;
$$;

-- Each participant confirms independently. The report is archived only after BOTH approvals.
create or replace function public.confirm_item_handover(p_handover_id uuid)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_handover public.handover_records%rowtype;
  v_claim public.claims%rowtype;
  v_item public.items%rowtype;
  v_is_finder boolean;
  v_is_owner boolean;
begin
  select * into v_handover from public.handover_records where id = p_handover_id for update;
  if not found then raise exception 'Handover record not found'; end if;
  select * into v_claim from public.claims where id = v_handover.claim_id;
  select * into v_item from public.items where id = v_handover.item_id for update;
  if v_claim.status <> 'accepted' then raise exception 'The claim must be accepted first'; end if;
  if v_item.status = 'returned' then return 'already_archived'; end if;

  if v_item.report_type = 'lost' then
    v_is_owner := auth.uid() = v_item.user_id;
    v_is_finder := auth.uid() = v_claim.claimant_id;
  else
    v_is_finder := auth.uid() = v_item.user_id;
    v_is_owner := auth.uid() = v_claim.claimant_id;
  end if;
  if not (v_is_finder or v_is_owner) then
    raise exception 'Only the finder or the owner can confirm this handover';
  end if;

  update public.handover_records
    set finder_confirmed = finder_confirmed or v_is_finder,
        owner_confirmed = owner_confirmed or v_is_owner
    where id = p_handover_id
    returning * into v_handover;

  if v_handover.finder_confirmed and v_handover.owner_confirmed then
    update public.items set status = 'returned', updated_at = now() where id = v_item.id;
    insert into public.found_archive(item_id, claim_id, handover_id, finder_confirmed_at, owner_confirmed_at, item_name, category, campus_id, report_type, finder_user_id, owner_user_id)
      values (v_item.id, v_claim.id, v_handover.id, now(), now(), v_item.name, v_item.category, v_item.campus_id, v_item.report_type,
        case when v_item.report_type = 'lost' then v_claim.claimant_id else v_item.user_id end,
        case when v_item.report_type = 'lost' then v_item.user_id else v_claim.claimant_id end)
      on conflict (item_id) do nothing;
    update public.handover_records set completed_at = coalesce(completed_at, now()) where id = p_handover_id;
    return 'archived';
  end if;
  return 'waiting_for_other_confirmation';
end;
$$;

revoke all on function public.review_item_claim(uuid, boolean) from public;
revoke all on function public.confirm_item_handover(uuid) from public;
grant execute on function public.review_item_claim(uuid, boolean) to authenticated;
grant execute on function public.confirm_item_handover(uuid) to authenticated;

-- Do not allow clients to edit handover flags or create archive rows directly.
-- Confirmation and archive transitions must go through the server-side RPC above.


-- FOUNDRA recovery workflow extensions: richer item matching, collection requests,
-- private messaging, voice-call signalling metadata, and participant-only archive.
alter table public.profiles add column if not exists department text;
alter table public.profiles add column if not exists programme text;
alter table public.profiles add column if not exists study_year text;
alter table public.items add column if not exists brand text;
alter table public.items add column if not exists model text;
alter table public.items add column if not exists distinguishing_details text;
alter table public.claims add column if not exists request_message text;
alter table public.found_archive add column if not exists finder_user_id uuid references auth.users(id) on delete restrict;
alter table public.found_archive add column if not exists owner_user_id uuid references auth.users(id) on delete restrict;

create index if not exists items_match_filter_idx on public.items(campus_id, report_type, status, category, color, location, occurred_at desc);
create index if not exists items_brand_model_idx on public.items using gin (to_tsvector('english', coalesce(brand,'') || ' ' || coalesce(model,'') || ' ' || coalesce(distinguishing_details,'')));

-- A collection request is represented by a claim. The listing creator is the finder
-- for a FOUND listing; the requester is the owner/receiver.
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  claim_id uuid not null unique references public.claims(id) on delete cascade,
  item_id uuid not null references public.items(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key(conversation_id,user_id)
);
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create table if not exists public.call_sessions (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  initiated_by uuid not null references auth.users(id),
  participant_id uuid not null references auth.users(id),
  status text not null default 'ringing' check (status in ('ringing','accepted','declined','ended','missed')),
  provider_room_id text,
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.call_sessions enable row level security;

create policy "Members can view their conversations" on public.conversations
  for select to authenticated using (exists(select 1 from public.conversation_members cm where cm.conversation_id=id and cm.user_id=auth.uid()));
create policy "Members can view conversation membership" on public.conversation_members
  for select to authenticated using (user_id=auth.uid());
create policy "Conversation members read messages" on public.messages
  for select to authenticated using (exists(select 1 from public.conversation_members cm where cm.conversation_id=messages.conversation_id and cm.user_id=auth.uid()));
create policy "Conversation members send messages as themselves" on public.messages
  for insert to authenticated with check (sender_id=auth.uid() and exists(select 1 from public.conversation_members cm where cm.conversation_id=messages.conversation_id and cm.user_id=auth.uid()));
create policy "Participants read call sessions" on public.call_sessions
  for select to authenticated using (auth.uid() in (initiated_by,participant_id) and exists(select 1 from public.conversation_members cm where cm.conversation_id=call_sessions.conversation_id and cm.user_id=auth.uid()));
create policy "Participants initiate call sessions" on public.call_sessions
  for insert to authenticated with check (initiated_by=auth.uid() and exists(select 1 from public.conversation_members cm where cm.conversation_id=call_sessions.conversation_id and cm.user_id=auth.uid()));
create policy "Participants update call sessions" on public.call_sessions
  for update to authenticated using (auth.uid() in (initiated_by,participant_id)) with check (auth.uid() in (initiated_by,participant_id));

-- Replace public archive access with access limited to the owner, finder and admins.
drop policy if exists "Public can view completed return archive" on public.found_archive;
create policy "Only return participants can view archive" on public.found_archive
  for select to authenticated using (
    auth.uid() in (finder_user_id, owner_user_id)
    or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')
  );

-- Return only a safe subset of member details to authenticated campus users.
-- Never include student ID, phone number, private email, address or credentials.
create or replace function public.get_member_public_profile(p_user_id uuid)
returns table(full_name text, role text, department text, programme text, study_year text, campus_id text)
language sql stable security definer set search_path=public,pg_temp as $$
  select p.full_name, p.role, p.department, p.programme, p.study_year, p.campus_id
  from public.profiles p
  join public.profiles viewer on viewer.id=auth.uid() and viewer.campus_id=p.campus_id
  where p.id=p_user_id and auth.uid() is not null;
$$;
revoke all on function public.get_member_public_profile(uuid) from public;
grant execute on function public.get_member_public_profile(uuid) to authenticated;

-- Once the listing owner accepts a collection request, create a private conversation
-- between the listing creator and requester. The caller must be the listing creator.
create or replace function public.review_item_claim(p_claim_id uuid, p_accept boolean)
returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare
  v_claim public.claims%rowtype;
  v_item public.items%rowtype;
  v_handover_id uuid;
  v_conversation_id uuid;
begin
  select * into v_claim from public.claims where id=p_claim_id for update;
  if not found then raise exception 'Collection request not found'; end if;
  select * into v_item from public.items where id=v_claim.item_id for update;
  if not found or v_item.user_id<>auth.uid() then raise exception 'Only the listing owner can review this request'; end if;
  if v_claim.status<>'pending' then raise exception 'This request has already been reviewed'; end if;
  update public.claims set status=case when p_accept then 'accepted' else 'rejected' end where id=p_claim_id;
  insert into public.notifications(user_id,title,body)
    values(v_claim.claimant_id, case when p_accept then 'Collection request accepted' else 'Collection request declined' end,
      case when p_accept then 'The finder accepted your request. You can now coordinate a safe handover.' else 'The finder declined this collection request.' end);
  if p_accept then
    insert into public.handover_records(item_id,claim_id) values(v_item.id,p_claim_id) on conflict(claim_id) do nothing;
    select id into v_handover_id from public.handover_records where claim_id=p_claim_id;
    insert into public.conversations(claim_id,item_id) values(p_claim_id,v_item.id) on conflict(claim_id) do nothing;
    select id into v_conversation_id from public.conversations where claim_id=p_claim_id;
    insert into public.conversation_members(conversation_id,user_id) values(v_conversation_id,v_item.user_id),(v_conversation_id,v_claim.claimant_id) on conflict do nothing;
    return v_handover_id;
  end if;
  return null;
end; $$;

-- Create a notification for the listing owner when a new collection request is made.
create or replace function public.notify_listing_owner_of_request()
returns trigger language plpgsql security definer set search_path=public,pg_temp as $$
declare v_item public.items%rowtype;
begin
  select * into v_item from public.items where id=new.item_id;
  if found and v_item.user_id<>new.claimant_id then
    insert into public.notifications(user_id,title,body)
      values(v_item.user_id,'New collection request','A campus member believes this item may belong to them and requested collection.');
  end if;
  return new;
end; $$;
drop trigger if exists on_collection_request_created on public.claims;
create trigger on_collection_request_created after insert on public.claims
  for each row execute procedure public.notify_listing_owner_of_request();

comment on table public.call_sessions is 'Stores private call session metadata. Real-time voice requires a WebRTC provider/signalling service and TURN infrastructure.';
comment on table public.found_archive is 'Completed returns. Search is limited to the involved owner/finder and authorised administrators.';
