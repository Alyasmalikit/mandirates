-- MandiRates marketplace: anti-spam rules (run once in Supabase > SQL Editor, after schema.sql).
-- NOT yet run on a real database. If you see an error, copy it and send it to me.

create index if not exists listings_owner_idx on listings (owner, created_at desc);

create or replace function check_listing_rules() returns trigger language plpgsql security definer set search_path = public as $$
declare
  txt text;
  n int;
begin
  txt := coalesce(new.crop,'') || ' ' || coalesce(new.district,'') || ' ' || coalesce(new.state,'') || ' ' || coalesce(new.note,'');

  -- 1) No links or email addresses (people use them to skip the contact rules)
  if txt ~* '(https?://|www\.|wa\.me|t\.me|@|[a-z0-9]\.(com|in|net|org|co)([^a-z]|$))' then
    raise exception 'Please do not put links or email addresses in a listing.';
  end if;

  -- 2) No phone numbers in the text. Buyers see the number when they unlock it.
  if txt ~ '[6-9][0-9]{4}[ .-]?[0-9]{5}' or txt ~ '[0-9]{8,}' then
    raise exception 'Please do not put phone numbers in a listing. Buyers see your number when they unlock it.';
  end if;

  -- 3) At most 20 active listings per person
  select count(*) into n from listings where owner = new.owner and status = 'active';
  if n >= 20 then
    raise exception 'You already have 20 active listings. Mark some as sold first.';
  end if;

  -- 4) At most 8 new listings in 24 hours
  select count(*) into n from listings where owner = new.owner and created_at > now() - interval '24 hours';
  if n >= 8 then
    raise exception 'You can post up to 8 listings a day. Please try again tomorrow.';
  end if;

  -- 5) No identical listing twice in 24 hours
  if exists (
    select 1 from listings
    where owner = new.owner and kind = new.kind and lower(crop) = lower(new.crop) and lower(state) = lower(new.state)
      and qty_quintal = new.qty_quintal and price_per_quintal = new.price_per_quintal
      and created_at > now() - interval '24 hours'
  ) then
    raise exception 'You already posted this same listing in the last 24 hours.';
  end if;

  -- tidy the text
  new.crop := btrim(new.crop);
  new.state := btrim(new.state);
  new.district := nullif(btrim(coalesce(new.district,'')), '');
  new.note := nullif(btrim(coalesce(new.note,'')), '');
  return new;
end $$;

drop trigger if exists listings_rules on listings;
create trigger listings_rules before insert on listings for each row execute function check_listing_rules();
