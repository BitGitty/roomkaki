-- Moderation from the owner's Telegram (2026-12-05: 4 real posts waited 9 days for approval).
-- The Telegram job lists new pending posts with Approve/Reject buttons; only the owner's chat id can press them
-- (checked in telegram_job.py); these RPCs only touch PENDING rows.
create or replace function job_pending_listings(p_secret text)
returns table (id bigint, listing_kind text, title text, description text, price_month int, area text, station text,
               room_type text, contact_phone text, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not job_ok(p_secret) then raise exception 'denied'; end if;
  return query select l.id, l.listing_kind::text, l.title, l.description, l.price_month::int, l.area, l.station,
                      l.room_type::text, l.contact_phone, l.created_at
               from listings l where l.status = 'pending' order by l.id;
end $$;

create or replace function job_moderate(p_secret text, p_id bigint, p_approve boolean)
returns text language plpgsql security definer set search_path = public as $$
begin
  if not job_ok(p_secret) then raise exception 'denied'; end if;
  update listings set status = case when p_approve then 'live' else 'rejected' end, updated_at = now()
   where id = p_id and status = 'pending';
  return case when found then (case when p_approve then 'live' else 'rejected' end) else 'already handled' end;
end $$;

revoke all on function job_pending_listings(text), job_moderate(text, bigint, boolean) from public;
grant execute on function job_pending_listings(text), job_moderate(text, bigint, boolean) to anon;
