import { NextResponse } from "next/server";
import {
  SESSION_COOKIE, SESSION_MAX_AGE, checkCredentials, clearLoginFailures,
  clientIp, createSession, loginLocked, recordLoginFailure,
} from "@/lib/auth";

export async function POST(req) {
  const ip = clientIp(req);
  if (loginLocked(ip)) {
    return NextResponse.json({ error: "Too many attempts. Try again in a few minutes." }, { status: 429 });
  }

  const body = await req.json().catch(() => ({}));
  const result = await checkCredentials(String(body.username ?? ""), String(body.password ?? ""));
  if (!result) {
    recordLoginFailure(ip);
    return NextResponse.json({ error: "Incorrect username or password." }, { status: 401 });
  }

  clearLoginFailures(ip);
  const res = NextResponse.json({ status: "ok", mustChange: result.mustChange });
  res.cookies.set(SESSION_COOKIE, createSession(SESSION_MAX_AGE, result.mustChange), {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    path: "/",
    maxAge: SESSION_MAX_AGE,
  });
  return res;
}
