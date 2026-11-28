# NIT KKR CLUBS

One app for every club, event and induction at NIT Kurukshetra, plus placement stats and previous year papers.

- **Frontend:** a single `index.html` (no build step), hosted free on Netlify.
- **Backend:** [Supabase](https://supabase.com) (Postgres database, login, image storage, live updates).
- **Code:** GitHub. Every push redeploys the site automatically.

```
GitHub repo ──push──▶ Netlify (website)  ──talks to──▶ Supabase (database + login + images)
```

---

## What's in this repo

| Path | What it is |
|---|---|
| `index.html` | The whole app (Clubs, My registrations, Placements, Placement trends, PYQ Hub) |
| `config.js` | **You edit this.** Your Supabase URL and public key go here |
| `vendor/supabase.js` | Supabase's official JavaScript client (v2.117.3), bundled so the site doesn't depend on a CDN |
| `p/` | Scans of the previous year question papers used by PYQ Hub |
| `supabase/schema.sql` | Creates all tables, security rules and image storage. Run once in Supabase |
| `supabase/seed.sql` | Sample clubs, events and posts. Run once after the schema |
| `supabase/tests/` | Security tests used during development (optional, local Postgres only) |

### Who can do what (enforced by the database, not just the UI)

| Action | Visitor (not logged in) | Student | Club admin |
|---|---|---|---|
| See clubs, events, posts | ✅ | ✅ | ✅ |
| Register for an upcoming event | ❌ | ✅ (only themselves, once) | ✅ |
| Follow a club | ❌ | ✅ | ✅ |
| See who registered | ❌ | Only their own registrations | Names and roll numbers for **their club's** events only |
| Create / delete events, inductions, posts | ❌ | ❌ | **Own club only** |
| Edit club bio, logo, banner | ❌ | ❌ | **Own club only** |
| Become an admin | ❌ | ❌ (impossible from the app) | Only set up by you in the SQL Editor |

---

## Setup — step by step (about 30 minutes)

You need free accounts on **GitHub**, **Supabase** and **Netlify**. Sign up for Netlify with your GitHub account. That makes step 8 easier.

### Step 1 — Create the Supabase project

1. Go to **supabase.com** → **Start your project** → sign in with GitHub.
2. Click **New project**.
   - **Name:** `nitkkr-clubs`
   - **Database password:** click *Generate*, then save it somewhere safe (you rarely need it).
   - **Region:** **Mumbai (ap-south-1)**, closest to Kurukshetra, so the app is faster.
3. Click **Create new project** and wait 1–2 minutes until it says it's ready.

### Step 2 — Create the database (tables, rules, storage)

1. In the left sidebar open **SQL Editor** → **New query**.
2. Open `supabase/schema.sql` from this repo, copy **everything**, paste it in, click **Run**.
   You should see *Success. No rows returned*.
3. Click **New query** again, paste all of `supabase/seed.sql`, click **Run**.
4. Check: open **Table Editor** → `clubs` should show 8 clubs, `events` should show 17 events.

> ⚠️ **Gotcha:** run `schema.sql` **before** `seed.sql`. Both files are safe to run again if something went wrong halfway.

### Step 3 — Turn off email confirmation

Students log in with their **roll number**. The app turns it into an email address behind the scenes (`12312045@nitkkr.ac.in`), so Supabase must not try to send confirmation emails.

1. Left sidebar → **Authentication** → **Sign In / Providers** (on some dashboards: *Providers* → *Email*).
2. Make sure **Email** is **enabled**.
3. Turn **OFF** **"Confirm email"** → **Save**.

> ⚠️ **Gotcha:** if you skip this, sign-up shows *"Account created, but Confirm email is ON"* and students can't log in.

### Step 4 — Create the club admin accounts

Admins can't sign up from the app. You create them here, one per club.

**4a. Create the login.** Left sidebar → **Authentication** → **Users** → **Add user** → **Create new user**:

- **Email:** `<admin id>@nitkkr.ac.in`, for example `codingclub_admin@nitkkr.ac.in`
- **Password:** choose one and give it to that club's head
- ✅ tick **Auto Confirm User**
- Click **Create user**

**4b. Make it an admin of its club.** Go to **SQL Editor** → **New query**, then run (change the values):

```sql
select public.make_admin('codingclub_admin@nitkkr.ac.in', 'codingclub_admin', 'Coding Club Admin', 'c1');
```

You should see `OK: codingclub_admin now manages club c1`. The admin then logs in on the **Club admin** tab with admin ID `codingclub_admin` and that password.

**Club IDs:**

| Club | ID | Suggested admin ID |
|---|---|---|
| Coding Club | `c1` | `codingclub_admin` |
| Robotics Society | `c2` | `robotics_admin` |
| AI & ML Club | `c3` | `aiml_admin` |
| Cyber Security Cell | `c4` | `cyber_admin` |
| Rhythm Dance Club | `c5` | `dance_admin` |
| Dramatics Society | `c6` | `drama_admin` |
| Sargam Music Club | `c7` | `music_admin` |
| Lens Photography Club | `c8` | `photo_admin` |

> 💡 One person can manage two clubs: run `make_admin` twice with the same email and different club IDs.
> 💡 To add a new club: `insert into public.clubs (id, name, category, hue, bio) values ('c9', 'Quiz Club', 'Cultural', 50, 'Your bio');`

### Step 5 — Connect the app to Supabase

1. In Supabase: **Project Settings** (gear icon) → **API** (or **API Keys**).
2. Copy the **Project URL** (looks like `https://abcdxyz.supabase.co`).
3. Copy the **anon public** key (or the **publishable** key, starting `sb_publishable_`).
4. Open `config.js` in this repo and replace the two placeholders:

```js
window.NITKKR_CONFIG = {
  SUPABASE_URL: 'https://abcdxyz.supabase.co',
  SUPABASE_ANON_KEY: 'eyJhbGciOi...your key...',
  EMAIL_DOMAIN: 'nitkkr.ac.in'
};
```

> ⚠️ **Gotcha — never use the `service_role` / `secret` key.** It bypasses every security rule, and anyone can read your website's code. The anon / publishable key is designed to be public. The database rules protect your data.

### Step 6 — Test it on your computer (optional but recommended)

Double-click `index.html` to open it in Chrome. Or, for the most reliable result, run a tiny local server in the repo folder:

```bash
npx serve .          # needs Node.js, then open the address it prints
# or:  python -m http.server 8000   → open http://localhost:8000
```

Try: sign up with a roll number → register for an event → log out → log in as `codingclub_admin` → create an event → log back in as the student and check it's there.

### Step 7 — Put the code on GitHub

**Option A — no Git installed (easiest):**

1. github.com → **+** (top right) → **New repository** → name `nitkkr-clubs` → **Public** or **Private** → **Create repository**.
2. On the new repo page click **uploading an existing file**.
3. Drag in **everything inside** this folder: `index.html`, `config.js`, `README.md`, `.gitignore`, and the folders `p`, `supabase`, `vendor`.
4. Click **Commit changes**.

> ⚠️ **Gotcha:** drag the *contents* of the folder, not the folder itself. `index.html` must be at the top level of the repo.
> ⚠️ **Gotcha:** `.gitignore` is hidden on Mac/Windows. Press `Cmd+Shift+.` (Mac) or enable *Show hidden files* (Windows) to see it. It's optional.

**Option B — with Git (terminal):**

```bash
cd nitkkr-clubs
git init
git add .
git commit -m "NIT KKR CLUBS with Supabase backend"
git branch -M main
git remote add origin https://github.com/<your-username>/nitkkr-clubs.git
git push -u origin main
```

When Git asks for a password, use a **Personal Access Token** (GitHub → Settings → Developer settings → Personal access tokens), not your GitHub password.

### Step 8 — Deploy on Netlify (auto-updates from GitHub)

1. app.netlify.com → **Add new site** → **Import an existing project** → **GitHub** → allow access → pick `nitkkr-clubs`.
2. Settings:
   - **Build command:** leave **empty**
   - **Publish directory:** `.` (a single dot)
3. Click **Deploy**. In about a minute you get a link like `random-name.netlify.app`.
4. **Site configuration → Change site name** → for example `nitkkr-clubs` → your app is at `https://nitkkr-clubs.netlify.app`.

From now on, every time you push to GitHub (or upload a changed file on github.com), Netlify redeploys automatically.

### Step 9 — Tell Supabase your website address

Supabase → **Authentication** → **URL Configuration** → **Site URL** → paste your Netlify link → **Save**.

### Step 10 — Final checks

- [ ] Sign up as a student on your phone, register for an event.
- [ ] Log in as the Coding Club admin on your laptop → **See list** shows that student's name and roll number.
- [ ] Create an event as the admin → it appears on the phone within a second or two (live updates).
- [ ] **Security test:** as the Coding Club admin, open Dance Club's page. It should say *View only*. Your data rules also block it even if someone edits the page's code.

---

## Troubleshooting

| You see | Fix |
|---|---|
| "Connect your database" screen | `config.js` still has the placeholders, or the file wasn't uploaded. Fix and push again. |
| "Account created, but Confirm email is ON" | Step 3: turn off **Confirm email**. |
| "Wrong admin ID or password" | Check the user exists in **Authentication → Users** with email `<admin id>@nitkkr.ac.in` and **was confirmed** (tick *Auto Confirm User*). |
| Admin logs in but sees "No club assigned yet" | Run `make_admin(...)` from step 4b for that email. |
| "This account is not a club admin" | That login is a student account. Run `make_admin` for it, or use the Student tab. |
| "Not allowed: you can only manage your own club." | Working as intended: the database blocked an action on another club. |
| Poster upload fails | Use a JPG/PNG. The app shrinks images automatically, and the storage limit is 2 MB each. |
| App was fine, now nothing loads | Free Supabase projects **pause after ~1 week without visits**. Open the Supabase dashboard → **Restore project**. Open the app the day before any demo. |
| Events don't update live | Supabase → **Database → Publications → supabase_realtime** → make sure `events` and `posts` are ticked. |
| `relation "storage.buckets" does not exist` when running schema.sql | You're not running it inside Supabase. It must be the Supabase SQL Editor. |

---

## Notes

- **Placements, Placement trends and PYQ Hub** are still static pages inside `index.html`. Their "Add record" buttons save only in the viewer's browser. Moving them into Supabase works the same way as the clubs tables.
- **Roll numbers** are accepted as 5–12 letters/digits (e.g. `12312045` or `21CS045`).
- **Password reset** isn't built in yet, because no emails are sent. An admin can reset a student's password in **Authentication → Users → … → Reset password / Update user**.
- **Logos and photos** of companies belong to their respective owners. PYQ scans carry the source's watermark.
- **Security tests** (`supabase/tests/`) run the real `schema.sql` on a local Postgres with stand-in auth/storage schemas. They check 25 attack and permission cases (students can't become admins, admins can't touch other clubs, visitors can't see who registered, and so on).
