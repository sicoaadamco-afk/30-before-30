# Optional: sign-in and sync for the website

Without this, the website works fully, and each person's journal is saved in
their own browser. With it, people can sign in with their email (no password)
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

## 3. Point sign-in links at the website

Leave the email templates as they are: the default "Magic link or OTP" email
already carries a sign-in link, and editing templates needs your own email
server (SMTP), which this app does not need.

**Authentication > URL Configuration**: set **Site URL** to the website address
(for example `https://yourname.github.io/30-before-30/`) and add the same
address under **Redirect URLs**.

Tip: open the email on the same device and browser you asked for it from,
then tap the link.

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
