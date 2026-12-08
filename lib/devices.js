import crypto from "crypto";
import { query } from "./db";
import { getSettings } from "./settings";
import { distanceMeters, reverseGeocode } from "./geocode";

// A paired device counts as online if it reported within the last 3 minutes
// (the app reports on movement and sends a heartbeat every minute).
const ONLINE_WINDOW_MS = 3 * 60 * 1000;
const PAIR_TTL_MINUTES = 60;
// No 0/O or 1/I so the code is easy to read out and type.
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function newCode() {
  let s = "";
  for (let i = 0; i < 8; i++) s += ALPHABET[crypto.randomInt(ALPHABET.length)];
  return s;
}
const newToken = () => crypto.randomBytes(24).toString("hex");
const formatCode = c => `${c.slice(0, 4)}-${c.slice(4)}`;
export const normalizeCode = v => String(v ?? "").toUpperCase().replace(/[^A-Z0-9]/g, "");

function toDevice(row) {
  const claimed = Boolean(row.claimed_at);
  const online = claimed && Boolean((row.seen_at ?? row.located_at) && Date.now() - (row.seen_at ?? row.located_at).getTime() < ONLINE_WINDOW_MS);
  const pairingOpen = !claimed && row.pairing_code && row.pairing_expires_at && row.pairing_expires_at > new Date();
  return {
    id: row.id,
    name: row.name,
    platform: row.platform,
    model: row.model,
    battery: row.battery,
    claimed,
    online,
    locationOff: claimed && Boolean(row.location_off),
    pairingCode: pairingOpen ? formatCode(row.pairing_code) : null,
    pairingExpiresAt: pairingOpen ? row.pairing_expires_at.toISOString() : null,
    createdAt: row.created_at.toISOString(),
    location: row.latitude != null
      ? {
          latitude: row.latitude,
          longitude: row.longitude,
          accuracy: row.accuracy,
          speed: row.speed,
          heading: row.heading,
          at: row.located_at?.toISOString() ?? null,
          placeName: row.place_name,
        }
      : null,
  };
}

export async function listDevices() {
  const { rows } = await query("select * from devices order by id");
  return rows.map(toDevice);
}

export async function getDeviceById(id) {
  const { rows } = await query("select * from devices where id = $1", [id]);
  return rows[0] ? toDevice(rows[0]) : null;
}

// Admin adds a device: it starts unpaired with a one-time code to type into the phone app.
export async function createDevice(name) {
  const { rows } = await query(
    `insert into devices (name, device_token, pairing_code, pairing_expires_at)
     values ($1, $2, $3, now() + make_interval(mins => $4)) returning *`,
    [name, newToken(), newCode(), PAIR_TTL_MINUTES]
  );
  return toDevice(rows[0]);
}

// New code AND new secret token: any phone that was paired before is cut off.
export async function regeneratePairing(id) {
  const { rows } = await query(
    `update devices set device_token = $2, pairing_code = $3, claimed_at = null,
       pairing_expires_at = now() + make_interval(mins => $4)
     where id = $1 returning *`,
    [id, newToken(), newCode(), PAIR_TTL_MINUTES]
  );
  return rows[0] ? toDevice(rows[0]) : null;
}

// The phone app trades the code for its secret upload token (once). Returns null if invalid/expired.
export async function claimDevice(code, { platform, model }) {
  const c = normalizeCode(code);
  if (c.length !== 8) return null;
  const { rows } = await query(
    `update devices set claimed_at = now(), pairing_code = null, pairing_expires_at = null,
       platform = $2, model = $3
     where pairing_code = $1 and claimed_at is null and pairing_expires_at > now()
     returning id, name, device_token`,
    [c, platform, model]
  );
  return rows[0] ? { id: rows[0].id, name: rows[0].name, deviceToken: rows[0].device_token } : null;
}

export async function renameDevice(id, name) {
  const { rows } = await query("update devices set name = $2 where id = $1 returning *", [id, name]);
  return rows[0] ? toDevice(rows[0]) : null;
}

export async function deleteDevice(id) {
  await query("delete from devices where id = $1", [id]);
}

// The phone unlinks itself.
export async function deleteDeviceByToken(token) {
  await query("delete from devices where device_token = $1 and claimed_at is not null", [token]);
}

// Returns false when the token is unknown or revoked (device removed or re-paired).
export async function saveDeviceLocation(token, { latitude, longitude, accuracy, speed, heading, battery, locationOff = false }) {
  const prev = (await query(
    "select latitude, longitude, place_name from devices where device_token = $1 and claimed_at is not null",
    [token]
  )).rows[0];
  if (!prev) return false;

  // Only call the geocoder on the first fix or after moving ~100 m, to save API quota.
  let placeName = prev.place_name;
  const moved = prev.latitude == null || distanceMeters(prev, { latitude, longitude }) > 100;
  if ((await getSettings()).geocodingEnabled && (!placeName || moved)) {
    placeName = (await reverseGeocode(latitude, longitude)) ?? placeName;
  }

  if (locationOff && prev.latitude != null) {
    // User switched location off: keep the last exact GPS fix, just flag it and record the check-in.
    await query(
      `update devices set location_off = true, seen_at = now(), battery = coalesce($2, battery)
       where device_token = $1 and claimed_at is not null`,
      [token, battery ?? null]
    );
    return true;
  }

  await query(
    `update devices set location_off = $9, seen_at = now(), latitude = $2, longitude = $3, accuracy = $4, speed = $5, heading = $6,
       battery = $7, place_name = $8, located_at = now()
     where device_token = $1 and claimed_at is not null`,
    [token, latitude, longitude, accuracy ?? null, speed ?? null, heading ?? null, battery ?? null, placeName ?? null, locationOff]
  );
  return true;
}
