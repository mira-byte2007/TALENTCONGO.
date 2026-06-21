-- ============================================================
-- TalentCongo — Schéma initial
-- À exécuter dans Supabase: SQL Editor > New query > Run
-- ============================================================

-- ============== PROFILES ==============
-- Étend auth.users avec les infos métier (rôle, plan, etc.)
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  account_type text not null default 'candidat' check (account_type in ('candidat', 'entreprise')),
  role text not null default 'user' check (role in ('user', 'recruiter', 'admin')),
  plan text not null default 'free' check (plan in ('free', 'pro', 'premium')),
  applications_this_month integer not null default 0,
  applications_reset_at date not null default current_date,
  created_at timestamptz not null default now()
);

-- Crée automatiquement un profil à chaque inscription
create function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data->>'full_name');
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ============== JOBS ==============
create table public.jobs (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  company text not null,
  city text,
  salary text,
  tags text[] not null default '{}',
  premium boolean not null default false,
  source text not null default 'manual' check (source in ('manual', 'acpe', 'reliefweb', 'community')),
  source_url text,
  external_id text unique,
  recruiter_id uuid references public.profiles(id) on delete set null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index jobs_is_active_idx on public.jobs (is_active);
create index jobs_city_idx on public.jobs (city);

-- ============== APPLICATIONS ==============
create table public.applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  job_id uuid not null references public.jobs(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, job_id)
);

-- ============== PAYMENTS ==============
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('plan_candidat', 'plan_recruteur', 'pub')),
  plan text,
  amount integer not null,
  provider text not null default 'openpay',
  openpay_transaction_id text,
  status text not null default 'pending' check (status in ('pending', 'completed', 'failed')),
  created_at timestamptz not null default now()
);

-- ============== CVS ==============
create table public.cvs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  data jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============== ADS (espace publicitaire) ==============
create table public.ads (
  id uuid primary key default gen_random_uuid(),
  advertiser_id uuid not null references public.profiles(id) on delete cascade,
  type text not null default 'upload' check (type in ('upload', 'ai_generated')),
  placement text not null default 'home_banner' check (placement in ('home_banner', 'jobs_banner', 'sponsored_listing')),
  image_url text,
  headline text,
  body_text text,
  target_link text,
  start_date date,
  end_date date,
  status text not null default 'pending' check (status in ('pending', 'active', 'expired', 'rejected')),
  payment_id uuid references public.payments(id),
  created_at timestamptz not null default now()
);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================

alter table public.profiles enable row level security;
alter table public.jobs enable row level security;
alter table public.applications enable row level security;
alter table public.payments enable row level security;
alter table public.cvs enable row level security;
alter table public.ads enable row level security;

-- Fonction utilitaire : l'utilisateur courant est-il admin ?
create function public.is_admin()
returns boolean as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$ language sql security definer stable;

-- ---------- PROFILES ----------
create policy "Lire son propre profil" on public.profiles
  for select using (auth.uid() = id or public.is_admin());

create policy "Modifier son propre profil" on public.profiles
  for update using (auth.uid() = id);

-- ---------- JOBS ----------
create policy "Tout le monde voit les offres actives" on public.jobs
  for select using (is_active = true or public.is_admin() or recruiter_id = auth.uid());

create policy "Un recruteur publie ses propres offres" on public.jobs
  for insert with check (recruiter_id = auth.uid() or public.is_admin());

create policy "Un recruteur modifie ses propres offres" on public.jobs
  for update using (recruiter_id = auth.uid() or public.is_admin());

-- ---------- APPLICATIONS ----------
create policy "Voir ses propres candidatures" on public.applications
  for select using (user_id = auth.uid() or public.is_admin());

create policy "Postuler à une offre" on public.applications
  for insert with check (user_id = auth.uid());

-- ---------- PAYMENTS ----------
create policy "Voir ses propres paiements" on public.payments
  for select using (user_id = auth.uid() or public.is_admin());
-- Les insertions/mises à jour de paiement passent uniquement par les Edge Functions
-- (clé service_role, qui contourne RLS) — pas de policy insert/update ici pour les utilisateurs.

-- ---------- CVS ----------
create policy "Gérer ses propres CV" on public.cvs
  for all using (user_id = auth.uid());

-- ---------- ADS ----------
create policy "Voir les pubs actives ou les siennes" on public.ads
  for select using (status = 'active' or advertiser_id = auth.uid() or public.is_admin());

create policy "Créer sa propre pub" on public.ads
  for insert with check (advertiser_id = auth.uid());

create policy "Modifier sa propre pub (avant validation)" on public.ads
  for update using (advertiser_id = auth.uid() or public.is_admin());
