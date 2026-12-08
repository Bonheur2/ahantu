import crypto from "node:crypto";
import { getAccount, verifyPassword } from "./account";

export const SESSION_COOKIE = "locate_session";
export const SESSION_MAX_AGE = 7 * 24 * 3600; // seconds (web cookie)

// Changing ADMIN_PASSWORD (or SESSION_SECRET) signs everyone out.
function secret() {
  return process.env.SESSION_SECRET || process.env.ADMIN_PASSWORD || "";
}

function sign(value) {
  return crypto.createHmac("sha256", secret()).update(value).digest("base64url");
}

// Token: "<expiry>.<flag>.<signature>". flag "1" = still on the default credentials, so the
// only thing this session may do is set new ones.
export function createSession(maxAge = SESSION_MAX_AGE, mustChange = false) {
  const exp = String(Math.floor(Date.now() / 1000) + maxAge);
  const flag = mustChange ? "1" : "0";
  return `${exp}.${flag}.${sign(`${exp}.${flag}`)}`;
}

// Returns false, or { mustChange } for a valid session.
export function verifySession(token) {
  if (!token || !secret()) return false;
  const [exp, flag, sig] = token.split(".");
  if (!exp || !flag || !sig || Number(exp) < Date.now() / 1000) return false;
  const a = Buffer.from(sig);
  const b = Buffer.from(sign(`${exp}.${flag}`));
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return false;
  return { mustChange: flag === "1" };
}

function digest(v) {
  return crypto.createHash("sha256").update(String(v)).digest();
}

// Returns null, or { mustChange }. Once the admin has chosen their own credentials (stored
// hashed in the database) the ADMIN_USERNAME / ADMIN_PASSWORD defaults stop working.
export async function checkCredentials(username, password) {
  const stored = await getAccount();
  if (stored) {
    const userOk = crypto.timingSafeEqual(digest(username), digest(stored.username));
    const passOk = verifyPassword(password, stored.hash);
    return userOk && passOk ? { mustChange: false } : null;
  }
  const expectedUser = process.env.ADMIN_USERNAME || "admin";
  const expectedPass = process.env.ADMIN_PASSWORD || "";
  if (!expectedPass) return null;
  const userOk = crypto.timingSafeEqual(digest(username), digest(expectedUser));
  const passOk = crypto.timingSafeEqual(digest(password), digest(expectedPass));
  return userOk && passOk ? { mustChange: true } : null;
}

// ---- Brute-force guard shared by the web and mobile login: 5 failures per IP per 15 minutes.
const g = globalThis;
const failures = (g.__loginFailures ??= new Map());
const WINDOW = 15 * 60 * 1000;

export function clientIp(req) {
  return req.headers.get("x-forwarded-for")?.split(",")[0].trim() || "local";
}

export function loginLocked(ip) {
  const e = failures.get(ip);
  return Boolean(e && Date.now() - e.first < WINDOW && e.count >= 5);
}

export function recordLoginFailure(ip) {
  const now = Date.now();
  const e = failures.get(ip);
  const fresh = e && now - e.first < WINDOW ? e : { first: now, count: 0 };
  fresh.count++;
  failures.set(ip, fresh);
}

export function clearLoginFailures(ip) {
  failures.delete(ip);
}
