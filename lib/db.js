import pg from "pg";

const g = globalThis;

function getPool() {
  if (!g.__pgPool) {
    if (!process.env.DATABASE_URL) throw new Error("DATABASE_URL is not set");
    g.__pgPool = new pg.Pool({
      connectionString: process.env.DATABASE_URL,
      ssl: process.env.DATABASE_SSL === "true" ? { rejectUnauthorized: false } : undefined,
      max: 5,
    });
  }
  return g.__pgPool;
}

const SCHEMA = `
create table if not exists people (
  id serial primary key,
  name text not null,
  email text,
  member_no text not null,
  type text not null default 'Student',
  share_token text not null unique,
  expires_at timestamptz not null,
  latitude double precision,
  longitude double precision,
  accuracy double precision,
  located_at timestamptz,
  created_at timestamptz not null default now()
);
alter table people add column if not exists place_name text;
alter table people alter column email drop not null;
create table if not exists devices (
  id serial primary key,
  name text not null,
  platform text not null default 'unknown',
  model text,
  device_token text not null unique,
  latitude double precision,
  longitude double precision,
  accuracy double precision,
  speed double precision,
  heading double precision,
  battery integer,
  place_name text,
  located_at timestamptz,
  created_at timestamptz not null default now()
);
alter table devices add column if not exists pairing_code text;
alter table devices add column if not exists pairing_expires_at timestamptz;
alter table devices add column if not exists claimed_at timestamptz;
alter table devices add column if not exists location_off boolean not null default false;
alter table devices add column if not exists seen_at timestamptz;
alter table devices add column if not exists login_username text;
alter table devices add column if not exists login_hash text;
create unique index if not exists devices_login_idx on devices (login_username) where login_username is not null;
create unique index if not exists devices_pairing_code_idx on devices (pairing_code) where pairing_code is not null;
create table if not exists messages (
  id serial primary key,
  device_id integer not null references devices(id) on delete cascade,
  sender text not null check (sender in ('admin','device')),
  body text not null,
  created_at timestamptz not null default now()
);
create table if not exists device_tasks (
  id serial primary key,
  device_id integer not null references devices(id) on delete cascade,
  title text not null,
  due_date text not null,
  due_time text,
  remind boolean not null default false,
  done boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists moods (
  device_id integer not null references devices(id) on delete cascade,
  day text not null,
  mood integer not null check (mood between 1 and 5),
  updated_at timestamptz not null default now(),
  primary key (device_id, day)
);
create index if not exists device_tasks_idx on device_tasks (device_id, id);
alter table messages add column if not exists image_url text;
create index if not exists messages_device_idx on messages (device_id, id);
create table if not exists settings (
  key text primary key,
  value text not null
);
`;

function ready() {
  if (!g.__pgReady) {
    g.__pgReady = getPool().query(SCHEMA).catch(err => {
      g.__pgReady = null;
      throw err;
    });
  }
  return g.__pgReady;
}

export async function query(text, params) {
  await ready();
  return getPool().query(text, params);
}
