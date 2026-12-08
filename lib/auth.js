import crypto from "node:crypto";

export const SESSION_COOKIE = "locate_session";
export const SESSION_MAX_AGE = 7 * 24 * 3600; // seconds (web cookie)

// Changing ADMIN_PASSWORD (or SESSION_SECRET) signs everyone out.
function secret() {
  return process.env.SESSION_SECRET || process.env.ADMIN_PASSWORD || "";
}

function sign(value) {
  return crypto.createHmac("sha256", secret()).update(value).digest("base64url");
}

export function createSession(maxAge = SESSION_MAX_AGE) {
  const exp = String(Math.floor(Date.now() / 1000) + maxAge);
  return `${exp}.${sign(exp)}`;
}

export function verifySession(token) {
  if (!token || !secret()) return false;
  const [exp, sig] = token.split(".");
  if (!exp || !sig || Number(exp) < Date.now() / 1000) return false;
  const a = Buffer.from(sig);
  const b = Buffer.from(sign(exp));
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

function digest(v) {
  return crypto.createHash("sha256").update(String(v)).digest();
}

export function checkCredentials(username, password) {
  const expectedUser = process.env.ADMIN_USERNAME || "admin";
  const expectedPass = process.env.ADMIN_PASSWORD || "";
  if (!expectedPass) return false;
  const userOk = crypto.timingSafeEqual(digest(username), digest(expectedUser));
  const passOk = crypto.timingSafeEqual(digest(password), digest(expectedPass));
  return userOk && passOk;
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
