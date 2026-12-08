import { query } from "./db";
import { isOurImage } from "./cloudinary";

const MAX_LEN = 2000;
const toMsg = r => ({ id: r.id, sender: r.sender, body: r.body, imageUrl: r.image_url ?? null, at: r.created_at.toISOString() });

export async function listMessages(deviceId, afterId = 0) {
  const { rows } = await query(
    "select id, sender, body, image_url, created_at from messages where device_id = $1 and id > $2 order by id limit 200",
    [deviceId, afterId]
  );
  return rows.map(toMsg);
}

export async function addMessage(deviceId, sender, body, imageUrl = null) {
  const text = String(body ?? "").trim().slice(0, MAX_LEN);
  const image = isOurImage(imageUrl) ? imageUrl : null;
  if (!text && !image) return null;
  const { rows } = await query(
    "insert into messages (device_id, sender, body, image_url) values ($1, $2, $3, $4) returning id, sender, body, image_url, created_at",
    [deviceId, sender, text, image]
  );
  return toMsg(rows[0]);
}

export async function deviceIdForToken(token) {
  const { rows } = await query("select id from devices where device_token = $1 and claimed_at is not null", [token]);
  return rows[0]?.id ?? null;
}
