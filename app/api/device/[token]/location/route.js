import { saveDeviceLocation } from "@/lib/devices";

const num = v => (typeof v === "number" && Number.isFinite(v) ? v : null);

// Public: the device's secret token is the credential. 410 tells the app it was removed.
export async function POST(req, { params }) {
  const { token } = await params;
  const b = await req.json().catch(() => null);
  const latitude = num(b?.latitude);
  const longitude = num(b?.longitude);
  if (latitude === null || longitude === null || Math.abs(latitude) > 90 || Math.abs(longitude) > 180) {
    return Response.json({ error: "invalid location" }, { status: 400 });
  }
  const battery = num(b.battery);
  const saved = await saveDeviceLocation(token, {
    latitude,
    longitude,
    accuracy: num(b.accuracy),
    speed: num(b.speed),
    heading: num(b.heading),
    locationOff: b.locationOff === true,
    battery: battery === null ? null : Math.max(0, Math.min(100, Math.round(battery))),
  });
  if (!saved) return Response.json({ error: "device removed" }, { status: 410 });
  return Response.json({ status: "ok" });
}
