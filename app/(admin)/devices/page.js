import { listDevices } from "@/lib/devices";
import { getSettings } from "@/lib/settings";
import PageHeader from "@/components/PageHeader";
import DevicesTable from "@/components/DevicesTable";
import AddDeviceButton from "@/components/AddDeviceButton";

export const metadata = { title: "Devices - Ahantu" };
export const dynamic = "force-dynamic";

export default async function DevicesPage() {
  const [devices, settings] = await Promise.all([listDevices(), getSettings()]);
  return (
    <>
      <PageHeader title="Devices" subtitle="Phones running the Ahantu app.">
        <AddDeviceButton baseUrl={settings.baseUrl} />
      </PageHeader>
      <DevicesTable devices={devices} />
    </>
  );
}
