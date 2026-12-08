import crypto from "node:crypto";
import { query } from "./db";

// The admin's own credentials, chosen after the first sign-in. The password is stored as a
// salted scrypt hash. To reset to the .env defaults: delete the admin_username and admin_password
// rows from the settings table.

export function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const hash = crypto.scryptSync(password, salt, 64);
  return `${salt.toString("hex")}:${hash.toString("hex")}`;
}

export function verifyPassword(password, stored) {
  const [saltHex, hashHex] = String(stored).split(":");
  if (!saltHex || !hashHex) return false;
  const expected = Buffer.from(hashHex, "hex");
  const actual = crypto.scryptSync(password, Buffer.from(saltHex, "hex"), expected.length);
  return crypto.timingSafeEqual(actual, expected);
}

export async function getAccount() {
  const { rows } = await query("select key, value from settings where key in ('admin_username', 'admin_password')");
  const m = Object.fromEntries(rows.map(r => [r.key, r.value]));
  return m.admin_username && m.admin_password ? { username: m.admin_username, hash: m.admin_password } : null;
}

export async function saveAccount(username, password) {
  for (const [key, value] of [["admin_username", username], ["admin_password", hashPassword(password)]]) {
    await query(
      `insert into settings (key, value) values ($1, $2) on conflict (key) do update set value = excluded.value`,
      [key, value]
    );
  }
}
