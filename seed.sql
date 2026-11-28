-- =====================================================================
--  NIT KKR CLUBS — sample data (run AFTER schema.sql)
--  Event dates are set relative to "now" so they always show as upcoming.
--  Safe to re-run: it skips clubs that already exist and only adds events/posts once.
-- =====================================================================

insert into public.clubs (id, name, category, hue, bio) values
 ('c1', 'Coding Club',           'Tech',     12,  'Competitive programming, hackathons and open source. We build, break and ship something every week.'),
 ('c2', 'Robotics Society',      'Tech',     200, 'From line followers to autonomous drones. Hands-on hardware, soldering nights and inter-college competitions.'),
 ('c3', 'AI & ML Club',          'Tech',     265, 'Paper readings, Kaggle squads and GenAI builds. Beginners welcome: we start from Python basics.'),
 ('c4', 'Cyber Security Cell',   'Tech',     150, 'CTFs, bug bounties and ethical hacking workshops. Learn to think like an attacker.'),
 ('c5', 'Rhythm Dance Club',     'Cultural', 330, 'Hip-hop, contemporary and classical. We perform at every fest and compete across the state.'),
 ('c6', 'Dramatics Society',     'Cultural', 40,  'Stage plays, nukkad natak and improv. Find your voice on and off the stage.'),
 ('c7', 'Sargam Music Club',     'Cultural', 290, 'Bands, acoustic sessions and open mics. Bring your instrument or just your voice.'),
 ('c8', 'Lens Photography Club', 'Cultural', 180, 'Photo walks, editing workshops and the annual campus exhibition.')
on conflict (id) do nothing;

do $$
begin
  if exists (select 1 from public.events) then
    raise notice 'Events already present - skipping sample events and posts.';
    return;
  end if;

  insert into public.events (club_id, title, type, starts_at, venue, description, created_by) values
   ('c1','HackNight 3.0','event',                    date_trunc('day', now()) + interval '3 days 18 hours','Main Auditorium','A 12-hour overnight hackathon. Teams of 2 to 4, food and swag provided, prizes for the top 3 teams.', null),
   ('c1','Intro to Competitive Programming','event', date_trunc('day', now()) + interval '6 days 16 hours','Lab 204, CSE Block','A beginner session on Codeforces, time complexity and how to practise. Bring your laptop.', null),
   ('c2','Robo Race 2026','event',                   date_trunc('day', now()) + interval '9 days 10 hours','Sports Ground','Build a bot, race it through an obstacle track. Kits available for first-years.', null),
   ('c2','Drone Building Workshop','event',          date_trunc('day', now()) + interval '13 days 14 hours','Workshop Hall','Assemble and fly a quadcopter in one afternoon. Limited to 40 seats.', null),
   ('c3','GenAI Bootcamp','event',                   date_trunc('day', now()) + interval '4 days 11 hours','Seminar Hall 1','Hands-on with LLM APIs: build a chatbot and a RAG app from scratch in 3 hours.', null),
   ('c3','Kaggle Day','event',                       date_trunc('day', now()) + interval '16 days 10 hours','Lab 301','Team up and compete on a live Kaggle dataset. Mentors from the final year will help.', null),
   ('c4','Capture The Flag: Winter Edition','event', date_trunc('day', now()) + interval '11 days 19 hours','Online + Lab 105','A jeopardy-style CTF with web, crypto and forensics challenges for all levels.', null),
   ('c5','Street Dance Battle','event',              date_trunc('day', now()) + interval '7 days 17 hours','Open Air Theatre','1v1 and crew battles judged by guest dancers. Open to all branches.', null),
   ('c6','Nukkad Natak Fest','event',                date_trunc('day', now()) + interval '10 days 16 hours','Central Lawn','Street plays on social themes by teams from across the campus.', null),
   ('c7','Open Mic Night','event',                   date_trunc('day', now()) + interval '2 days 19 hours','Cafeteria Stage','Songs, poetry, stand-up. Five minutes, one mic, your stage.', null),
   ('c7','Unplugged Jam','event',                    date_trunc('day', now()) + interval '15 days 18 hours','Music Room','An acoustic evening session. Walk in with any instrument.', null),
   ('c8','Photo Walk: Old City','event',             date_trunc('day', now()) + interval '5 days 7 hours','Main Gate (meet point)','A sunrise walk through the old city markets with tips on street photography.', null),
   ('c1','Coding Club Inductions','induction',       date_trunc('day', now()) + interval '8 days 15 hours','Lab 204, CSE Block','A short coding test followed by an interview. Open to first and second years.', null),
   ('c2','Robotics Recruitment Drive','induction',   date_trunc('day', now()) + interval '12 days 14 hours','Workshop Hall','Hardware, software and design roles. No prior experience needed, only curiosity.', null),
   ('c5','Dance Auditions','induction',              date_trunc('day', now()) + interval '6 days 16 hours','Dance Studio','Prepare a 60-second piece in any style. Freestyle round after.', null),
   ('c6','Dramatics Auditions','induction',          date_trunc('day', now()) + interval '14 days 15 hours','Mini Auditorium','Perform a monologue of your choice, or improvise on a given prompt.', null),
   ('c8','Lens Inductions','induction',              date_trunc('day', now()) + interval '17 days 15 hours','Seminar Hall 2','Submit 3 of your best photos and join a short portfolio chat.', null);

  -- Posts without an image get generated artwork in the app.
  insert into public.posts (club_id, caption, created_at) values
   ('c1','Last night at HackNight 2.0: 46 teams, zero sleep', now() - interval '4 days'),
   ('c1','Our open source sprint merged 30 PRs this week',     now() - interval '9 days'),
   ('c2','The bot that won us second place at TechFest',       now() - interval '5 days'),
   ('c3','Packed hall for our paper reading on transformers',  now() - interval '3 days'),
   ('c4','CTF scoreboard at midnight. So close!',              now() - interval '6 days'),
   ('c5','Fest night finale. Thank you for the energy',        now() - interval '2 days'),
   ('c6','Backstage before the annual play',                   now() - interval '8 days'),
   ('c7','Sunset jam on the terrace',                          now() - interval '4 days'),
   ('c8','Golden hour from the library rooftop',               now() - interval '7 days');
end $$;
