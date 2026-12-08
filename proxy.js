import { NextResponse } from "next/server";
import { SESSION_COOKIE, verifySession } from "@/lib/auth";

// Public: login page + APIs, recipient consent page + its location API, health check, and the
// phone app's pairing + location upload (a one-time code, then a secret device token).
const PUBLIC = [
  /^\/login$/, /^\/api\/auth\//, /^\/share\//, /^\/api\/location\//, /^\/api\/health$/,
  /^\/api\/device\//,
];

export function proxy(req) {
  const { pathname } = req.nextUrl;
  if (PUBLIC.some(re => re.test(pathname))) return NextResponse.next();

  if (!process.env.ADMIN_PASSWORD) {
    if (process.env.NODE_ENV === "production") {
      return new NextResponse("ADMIN_PASSWORD is not configured.", { status: 503 });
    }
    return NextResponse.next();
  }

  const session = verifySession(req.cookies.get(SESSION_COOKIE)?.value);
  if (session) {
    // Still on the default credentials: nothing else is reachable until new ones are set.
    if (session.mustChange && pathname !== "/change-credentials") {
      if (pathname.startsWith("/api/")) return NextResponse.json({ error: "Set new credentials first." }, { status: 403 });
      const url = req.nextUrl.clone();
      url.pathname = "/change-credentials";
      url.search = "";
      return NextResponse.redirect(url);
    }
    return NextResponse.next();
  }

  if (pathname.startsWith("/api/")) {
    return NextResponse.json({ error: "unauthorized" }, { status: 401 });
  }
  const url = req.nextUrl.clone();
  url.pathname = "/login";
  url.search = "";
  if (pathname !== "/") url.searchParams.set("next", pathname);
  return NextResponse.redirect(url);
}

export const config = {
  matcher: ["/((?!_next/|favicon.ico).*)"],
};
