# Optional: sign-in and sync for the website

Without this, the website works fully, and each person's journal is saved in
their own browser. With it, people can sign in with their email and a password
and their phone, tablet and computer share one journal. Each person only
ever sees their own entries.

It uses a free [Supabase](https://supabase.com) project.

## 1. Create the project

Sign up at supabase.com, choose **New project**, pick the Singapore region
(closest to the Philippines), and wait for it to start.

## 2. Create the table

Open **SQL Editor**, paste this, and press **Run**:

```sql
create table public.docs (
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  collection text not null,
  id         text not null,
  data       jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, collection, id)
);

alter table public.docs enable row level security;

create policy "Each person reads and writes only their own entries"
  on public.docs for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

alter publication supabase_realtime add table public.docs;
```

## 3. Point emails at the website

Sign-in uses email + password, so it works in any browser and in home-screen
apps. Supabase still sends two kinds of email: "Confirm your signup" when
someone creates an account, and "Reset password". Their links must lead back
to the website:

**Authentication > URL Configuration**: set **Site URL** to the website address
(for example `https://yourname.github.io/30-before-30/`) and add the same
address under **Redirect URLs**. If other apps share this Supabase project,
list their addresses under Redirect URLs too.

Optional: to skip the confirmation email entirely, turn off **Confirm email**
under **Authentication > Sign In / Providers > Email**.

Sharing the project with other apps is fine: this app stores its rows in the
`docs` table under collections that start with `t30/`, and each person only
sees their own rows.

## 4. Connect the website

**Project Settings > API**: copy the **Project URL** and the **publishable
(anon) key**. Both are safe to make public: the table rules above protect the
data. In the GitHub repository: **Settings > Secrets and variables > Actions >
Variables**, add `SUPABASE_URL` and `SUPABASE_KEY`, then re-run the
**Publish website** workflow.

To build by hand instead:

```
flutter build web --release --no-web-resources-cdn \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_KEY=your-publishable-key
```
