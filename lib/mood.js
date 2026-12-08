import { query } from "./db";

export async function saveMood(deviceId, day, mood) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(day ?? "") || !Number.isInteger(mood) || mood < 1 || mood > 5) return false;
  await query(
    `insert into moods (device_id, day, mood) values ($1,$2,$3)
     on conflict (device_id, day) do update set mood = excluded.mood, updated_at = now()`,
    [deviceId, day, mood]
  );
  return true;
}

export async function listMoods(deviceId, days = 14) {
  const { rows } = await query("select day, mood from moods where device_id = $1 order by day desc limit $2", [deviceId, days]);
  return rows;
}
