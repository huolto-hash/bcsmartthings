-- ============================================
-- UUDET TAULUT (LOGI, VARMUUSKOPIOT)
-- ============================================

-- ACTIVITY_LOG - Lokitaulun luonti
create table if not exists activity_log (
  id uuid default gen_random_uuid() primary key,
  user_id uuid not null,
  user_name text not null,
  company_id uuid not null,
  action text not null,
  entity_type text not null,
  entity_id uuid not null,
  details text,
  created_at timestamptz default now()
);

-- BACKUPS - Varmuuskopiotaulun luonti
create table if not exists backups (
  id uuid default gen_random_uuid() primary key,
  company_id uuid not null,
  backup_type text not null,
  status text default 'pending',
  record_count int default 0,
  file_count int default 0,
  file_url text,
  error_message text,
  created_at timestamptz default now(),
  completed_at timestamptz
);

-- ============================================
-- YRITYS-TAULUN PÄIVITYS (uudet kentät)
-- ============================================

alter table companies add column if not exists email text;
alter table companies add column if not exists phone text;
alter table companies add column if not exists address text;
alter table companies add column if not exists postal_code text;
alter table companies add column if not exists city text;
alter table companies add column if not exists website text;
alter table companies add column if not exists description text;
alter table companies add column if not exists business_id text;
alter table companies add column if not exists updated_at timestamptz;

-- ============================================
-- PROFIILI-TAULUN PÄIVITYS (yhteystiedot)
-- ============================================

alter table profiles add column if not exists phone text;
alter table profiles add column if not exists address text;
alter table profiles add column if not exists postal_code text;
alter table profiles add column if not exists city text;

-- ============================================
-- RLS (ROW LEVEL SECURITY) -KÄYTÄNNÖT
-- ============================================

-- 1. COMPANIES - Yritykset
alter table companies enable row level security;

-- Super admin näkee kaikki yritykset (vain lista)
create policy "Super admin näkee kaikki yritykset" on companies
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Company admin näkee vain oman yrityksensä
create policy "Company admin näkee oman yrityksensä" on companies
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.company_id = companies.id
    )
  );

-- Employee näkee vain oman yrityksensä
create policy "Employee näkee oman yrityksensä" on companies
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.company_id = companies.id
    )
  );

-- Päivitysoikeudet (vain company admin ja super admin)
create policy "Admin päivittää yritystä" on companies
  for update using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or (profiles.role = 'companyAdmin' and profiles.company_id = companies.id)
      )
    )
  );

-- 2. PROFILES - Käyttäjäprofiilit
alter table profiles enable row level security;

-- Kaikki näkevät omat tietonsa
create policy "Käyttäjä näkee omat tietonsa" on profiles
  for select using (auth.uid() = id);

-- Company admin näkee oman yrityksensä käyttäjät
create policy "Company admin näkee yrityksensä käyttäjät" on profiles
  for select using (
    exists (
      select 1 from profiles as p2
      where p2.id = auth.uid()
      and (
        p2.role = 'superAdmin'
        or (p2.role = 'companyAdmin' and p2.company_id = profiles.company_id)
      )
    )
  );

-- Käyttäjä päivittää omat tietonsa
create policy "Käyttäjä päivittää omia tietojaan" on profiles
  for update using (auth.uid() = id);

-- Super admin päivättää kaikkia
create policy "Super admin päivittää kaikkia" on profiles
  for all using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- 3. ACTIVITY_LOG - Lokit
alter table activity_log enable row level security;

-- Super admin näkee kaikki lokit
create policy "Super admin näkee kaikki lokit" on activity_log
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Yrityksen admin ja työntekijät näkevät oman yrityksensä lokit
create policy "Yritys näkee omat lokit" on activity_log
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or profiles.company_id = activity_log.company_id
      )
    )
  );

-- Lokit voi luoda kuka tahansa kirjautunut
create policy "Kirjautunut käyttäjä voi luoda lokimerkintöjä" on activity_log
  for insert with check (auth.uid() = user_id);

-- 4. BACKUPS - Varmuuskopiot
alter table backups enable row level security;

-- Super admin näkee kaikki varmuuskopiot
create policy "Super admin näkee kaikki varmuuskopiot" on backups
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Yritys näkee omat varmuuskopionsa
create policy "Yritys näkee omat varmuuskopionsa" on backups
  for all using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or profiles.company_id = backups.company_id
      )
    )
  );

-- 5. TASKS - Tehtävät
alter table tasks enable row level security;

-- Super admin näkee kaikki tehtävät (lista)
create policy "Super admin näkee kaikki tehtävät" on tasks
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Yritys näkee omat tehtävänsä
create policy "Yritys näkee omat tehtävänsä" on tasks
  for all using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or profiles.company_id = tasks.company_id
      )
    )
  );

-- 6. FORMS - Lomakkeet (EI SISÄLTÖÄ!)
alter table forms enable row level security;

-- Super admin näkee lomakemallien metatiedot (EI vastauksia)
create policy "Super admin näkee lomakemallit" on forms
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Yritys näkee omat lomakemallinsa
create policy "Yritys näkee omat lomakemallinsa" on forms
  for all using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or profiles.company_id = forms.company_id
      )
    )
  );

-- ============================================
-- STORAGE BUCKETIT
-- ============================================

-- Luo bucketit (jos ei ole)
create storage bucket if not exists "company-logos";
create storage bucket if not exists "form-attachments";
create storage bucket if not exists "task-attachments";
create storage bucket if not exists "backups";

-- Logo-bucketin käyttöoikeudet
alter storage bucket "company-logos" enable row level security;

-- Kaikki voivat ladata logoja
create policy "Ylläpito voi ladata logoja" on storage.objects
  for insert with check (
    bucket_id = 'company-logos'
    and exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role in ('superAdmin', 'companyAdmin')
    )
  );

-- Kaikki voivat lukea logoja
create policy "Kaikki voivat lukea logoja" on storage.objects
  for select using (
    bucket_id = 'company-logos'
  );

-- Ylläpito voi poistaa logoja
create policy "Ylläpito voi poistaa logoja" on storage.objects
  for delete using (
    bucket_id = 'company-logos'
    and exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role in ('superAdmin', 'companyAdmin')
    )
  );

-- ============================================
-- FUNKTIOT
-- ============================================

-- Funktio lokitustoiminnon kirjaamiseen
create or replace function log_action(
  p_user_id uuid,
  p_action text,
  p_entity_type text,
  p_entity_id uuid,
  p_details text default null
)
returns void as $$
declare
  v_user record;
  v_company_id uuid;
begin
  -- Haetaan käyttäjän tiedot
  select * into v_user from profiles where id = p_user_id;
  
  if v_user.company_id is not null then
    v_company_id := v_user.company_id;
  else
    v_company_id := p_entity_id; -- fallback
  end if;
  
  insert into activity_log (user_id, user_name, company_id, action, entity_type, entity_id, details)
  values (p_user_id, v_user.first_name || ' ' || v_user.last_name, v_company_id, p_action, p_entity_type, p_entity_id, p_details);
end;
$$ language plpgsql security definer;

-- ============================================
-- TASKS - TEHTÄVÄT
-- ============================================

create table if not exists tasks (
  id uuid default gen_random_uuid() primary key,
  title text not null,
  description text,
  company_id uuid not null,
  assigned_to text not null,
  created_by uuid not null,
  priority text default 'medium',
  status text default 'open',
  due_date timestamptz not null,
  created_at timestamptz default now(),
  completed_at timestamptz
);

alter table tasks enable row level security;

-- Super admin näkee kaikki tehtävät (lista)
create policy "Super admin näkee kaikki tehtävät" on tasks
  for select using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and profiles.role = 'superAdmin'
    )
  );

-- Yritys näkee omat tehtävänsä
create policy "Yritys näkee omat tehtävänsä" on tasks
  for all using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
      and (
        profiles.role = 'superAdmin'
        or profiles.company_id = tasks.company_id
      )
    )
  );

-- ============================================
-- INDEKSIT (SUORITUSKYKY)
-- ============================================

create index if not exists idx_tasks_company on tasks(company_id);
create index if not exists idx_tasks_status on tasks(status);
create index if not exists idx_tasks_due_date on tasks(due_date);
create index if not exists idx_activity_log_company on activity_log(company_id);
create index if not exists idx_activity_log_user on activity_log(user_id);
create index if not exists idx_activity_log_created on activity_log(created_at desc);
create index if not exists idx_backups_company on backups(company_id);
create index if not exists idx_forms_company on forms(company_id);
