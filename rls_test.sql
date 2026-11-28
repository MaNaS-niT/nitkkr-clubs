-- Security test: run after supabase_stubs.sql, schema.sql and seed.sql on a throwaway local Postgres database.
\set ON_ERROR_STOP 0
\pset footer off
-- users: two students, two admins
insert into auth.users (id,email,raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111','21cs045@nitkkr.ac.in','{"name":"Aarav Sharma","roll":"21cs045","role":"admin"}'),
 ('22222222-2222-2222-2222-222222222222','21cs012@nitkkr.ac.in','{"name":"Priya Verma","roll":"21CS012"}'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','codingclub_admin@nitkkr.ac.in','{}'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','dance_admin@nitkkr.ac.in','{}');
select public.make_admin('codingclub_admin@nitkkr.ac.in','codingclub_admin','Coding Club Admin','c1');
select public.make_admin('dance_admin@nitkkr.ac.in','dance_admin','Dance Club Admin','c5');
\echo '--- T1 trigger: student role forced, roll uppercased (expect student / 21CS045)'
select role, roll, name from profiles where id='11111111-1111-1111-1111-111111111111';

-- ===== as student 1 =====
set role authenticated; set request.jwt.claim.sub='11111111-1111-1111-1111-111111111111';
\echo '--- T2 student tries to become admin (expect ERROR permission denied)'
update profiles set role='admin' where id=auth.uid();
\echo '--- T3 student renames self (expect UPDATE 1)'
update profiles set name='Aarav S.' where id=auth.uid();
\echo '--- T4 student sees only own profile (expect 1)'
select count(*) from profiles;
\echo '--- T5 register for upcoming event (expect INSERT 0 1)'
insert into registrations (event_id) select id from events where title='HackNight 3.0';
\echo '--- T6 register twice (expect ERROR duplicate key)'
insert into registrations (event_id) select id from events where title='HackNight 3.0';
\echo '--- T7 register someone else (expect ERROR permission denied for column user_id)'
insert into registrations (user_id, event_id) select '22222222-2222-2222-2222-222222222222', id from events where title='Kaggle Day';
\echo '--- T8 student creates an event (expect ERROR permission denied / RLS)'
insert into events (club_id,title,starts_at) values ('c1','Fake event', now()+interval '1 day');
\echo '--- T9 student edits a club (expect UPDATE 0)'
update clubs set bio='hacked' where id='c1';
\echo '--- T10 follow + read own follows (expect 1)'
insert into follows (club_id) values ('c1'); select count(*) from follows;
\echo '--- T11 make_admin from the app (expect ERROR permission denied for function)'
select public.make_admin('21cs045@nitkkr.ac.in','x','x','c1');
\echo '--- T12 storage upload as student (expect ERROR RLS)'
insert into storage.objects (bucket_id,name) values ('media','c1/hack.jpg');
reset role;

-- ===== student 2 registers too =====
set role authenticated; set request.jwt.claim.sub='22222222-2222-2222-2222-222222222222';
insert into registrations (event_id) select id from events where title='HackNight 3.0';
\echo '--- T13 student 2 cannot see student 1 registration (expect 1 = own)'
select count(*) from registrations;
reset role;

-- ===== as Coding Club admin =====
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
\echo '--- T14 admin creates event for own club (expect INSERT 0 1)'
insert into events (club_id,title,type,starts_at,venue) values ('c1','Web Dev Bootcamp','event', now()+interval '5 days','Lab 1');
\echo '--- T15 admin creates event for another club (expect ERROR RLS)'
insert into events (club_id,title,starts_at) values ('c5','Fake dance event', now()+interval '5 days');
\echo '--- T16 admin sees registrants of own event with names (expect 2 rows)'
select p.name, p.roll from registrations r join events e on e.id=r.event_id join profiles p on p.id=r.user_id where e.title='HackNight 3.0' order by 2;
\echo '--- T17 admin edits own club bio (expect UPDATE 1) and other club (expect UPDATE 0)'
update clubs set bio='Updated bio' where id='c1';
update clubs set bio='hacked' where id='c5';
\echo '--- T18 admin uploads to own folder (expect INSERT 0 1) and other club folder (expect ERROR)'
insert into storage.objects (bucket_id,name) values ('media','c1/poster.jpg');
insert into storage.objects (bucket_id,name) values ('media','c5/poster.jpg');
\echo '--- T19 admin deletes other club event (expect DELETE 0)'
delete from events where club_id='c5';
\echo '--- T20 admin posts for own club (expect INSERT 0 1)'
insert into posts (club_id, caption) values ('c1','Hello from the admin');
reset role;

-- ===== anonymous visitor =====
set role anon; reset request.jwt.claim.sub;
\echo '--- T21 anon reads events & clubs (expect 18 and 8)'
select count(*) from events; select count(*) from clubs;
\echo '--- T22 anon reads registrations (expect ERROR permission denied)'
select count(*) from registrations;
\echo '--- T23 counts functions (expect HackNight 2 regs, c1 1 follower)'
select r.registrations from event_registration_counts() r join events e on e.id=r.event_id where e.title='HackNight 3.0';
select followers from club_follower_counts() where club_id='c1';
reset role;
\echo '--- T24 past-event registration blocked (expect ERROR RLS)'
update events set starts_at=now()-interval '1 day' where title='Kaggle Day';
set role authenticated; set request.jwt.claim.sub='22222222-2222-2222-2222-222222222222';
insert into registrations (event_id) select id from events where title='Kaggle Day';
reset role;
\echo '--- T25 club bio unchanged by attackers (expect Updated bio / original)'
select id, left(bio,20) from clubs where id in ('c1','c5') order by 1;
