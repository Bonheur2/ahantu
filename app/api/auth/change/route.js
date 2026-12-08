import { NextResponse } from "next/server";
import { SESSION_COOKIE, SESSION_MAX_AGE, checkCredentials, clientIp, createSession, loginLocked, recordLoginFailure, verifySession } from "@/lib/auth";
import { getAccount, saveAccount } from "@/lib/account";

// Not covered by the proxy's session check (all of /api/auth/ is public), so verify here.
export async function POST(req) {
  const session = verifySession(req.cookies.get(SESSION_COOKIE)?.value);
  if (!session) return NextResponse.json({ error: "unauthorized" }, { status: 401 });

  const ip = clientIp(req);
  if (loginLocked(ip)) return NextResponse.json({ error: "Too many attempts. Try again in a few minutes." }, { status: 429 });

  const b = await req.json().catch(() => ({}));
  const username = String(b.username ?? "").trim();
  const current = String(b.currentPassword ?? "");
  const password = String(b.newPassword ?? "");

  if (username.length < 3 || username.length > 40) return NextResponse.json({ error: "Username must be 3 to 40 characters." }, { status: 400 });
  if (password.length < 8) return NextResponse.json({ error: "Password must be at least 8 characters." }, { status: 400 });
  if (!/[A-Za-z]/.test(password) || !/\d/.test(password)) return NextResponse.json({ error: "Password needs letters and numbers." }, { status: 400 });
  if (password === current) return NextResponse.json({ error: "Choose a password different from the current one." }, { status: 400 });
  if (password.toLowerCase().includes(username.toLowerCase())) return NextResponse.json({ error: "Password must not contain the username." }, { status: 400 });

  // Re-check the current password against whichever credentials are active (the form's username
  // field holds the NEW name, so look up the current one).
  const stored = await getAccount();
  const currentUser = stored ? stored.username : process.env.ADMIN_USERNAME || "admin";
  if (!(await checkCredentials(currentUser, current))) {
    recordLoginFailure(ip);
    return NextResponse.json({ error: "The current password is incorrect." }, { status: 401 });
  }

  await saveAccount(username, password);
  const res = NextResponse.json({ status: "ok" });
  res.cookies.set(SESSION_COOKIE, createSession(SESSION_MAX_AGE, false), {
    httpOnly: true, sameSite: "lax", secure: process.env.NODE_ENV === "production", path: "/", maxAge: SESSION_MAX_AGE,
  });
  return res;
}
