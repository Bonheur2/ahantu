import { notFound } from "next/navigation";
import { getDeviceById } from "@/lib/devices";
import { getSettings } from "@/lib/settings";
import DeviceDetail from "@/components/DeviceDetail";

export const metadata = { title: "Device - Ahantu" };
export const dynamic = "force-dynamic";

export default async function DevicePage({ params }) {
  const id = Number((await params).id);
  const device = Number.isInteger(id) ? await getDeviceById(id) : null;
  if (!device) notFound();
  const settings = await getSettings();
  return <DeviceDetail device={device} baseUrl={settings.baseUrl} mapsKey={process.env.GOOGLE_MAPS_BROWSER_KEY || process.env.GOOGLE_MAPS_API_KEY || ""} />;
}
