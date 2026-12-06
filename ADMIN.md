# Marketplace admin: simple SQL (Supabase > SQL Editor)

**See the newest listings**
```
select id, kind, crop, qty_quintal, price_per_quintal, state, status, created_at from listings order by created_at desc limit 50;
```

**Hide one bad listing** (change 123 to the listing id)
```
update listings set status = 'hidden' where id = 123;
```

**See which listings were reported**
```
select listing_id, count(*) as reports from reports group by listing_id order by reports desc;
```
(A listing is hidden automatically after 3 reports.)

**Hide everything a person posted** (change the email)
```
update listings set status = 'hidden' where owner = (select id from profiles where email = 'person@example.com');
```

**Remove a person completely** (also deletes their listings)
```
delete from auth.users where email = 'person@example.com';
```

**Give someone Premium for 30 days**
```
update profiles set premium_until = greatest(coalesce(premium_until, now()), now()) + interval '30 days' where email = 'person@example.com';
```

**Mark a seller as verified** (blue badge on new listings)
```
update profiles set verified = true where email = 'person@example.com';
```
