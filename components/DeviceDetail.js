"use client";
import { ArrowLeft, KeyRound, MapPin, Pencil, TriangleAlert } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import ConfirmDeleteDialog from "./ConfirmDeleteDialog";
import DeviceChat from "./DeviceChat";
import DeviceMood from "./DeviceMood";
import DeviceTasks from "./DeviceTasks";
import LiveMap from "./LiveMap";
import PairingCode from "./PairingCode";

const fmt = iso => (iso ? new Date(iso).toLocaleString() : "-");

function Field({ label, children }) {
  return (
    <div className="d-field">
      <span>{label}</span>
      <strong>{children}</strong>
    </div>
  );
}

export default function DeviceDetail({ device, baseUrl, mapsKey }) {
  const router = useRouter();
  const [name, setName] = useState(device.name);
  const [msg, setMsg] = useState(null);
  const [mode, setMode] = useState("street");
  const [noStreet, setNoStreet] = useState(false);
  const [delOpen, setDelOpen] = useState(false);
  const [pairOpen, setPairOpen] = useState(false);

  const loc = device.location;
  const dirty = name.trim() !== device.name;
  const badge = !device.claimed ? "Pending" : device.online ? "Online" : "Offline";

  async function save() {
    const res = await fetch(`/api/devices/${device.id}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ name }),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) return setMsg({ type: "err", text: data.error || "Could not save." });
    setMsg({ type: "ok", text: "Saved." });
    router.refresh();
  }

  async function regenerate() {
    const res = await fetch(`/api/devices/${device.id}/pair`, { method: "POST" });
    if (!res.ok) throw new Error("failed");
    setPairOpen(false);
    router.refresh();
  }

  async function remove() {
    const res = await fetch(`/api/devices/${device.id}`, { method: "DELETE" });
    if (!res.ok) throw new Error("delete failed");
    router.push("/devices");
    router.refresh();
  }

  return (
    <div className="detail">
      <Link href="/devices" className="back"><ArrowLeft size={16} /> Back to devices</Link>

      <section className="s-card d-hero">
        <span className="avatar big">{device.name.slice(0, 2).toUpperCase()}</span>
        <div className="d-hero-copy">
          <h1>{device.name}</h1>
          <span>{[device.platform !== "unknown" ? device.platform : null, device.model].filter(Boolean).join(" · ") || "Not paired yet"}</span>
        </div>
        <span className={"badge " + (device.online ? "live" : "offline")}>{badge}</span>
      </section>

      <div className="detail-grid">
        <section className="s-card">
          <div className="s-head"><div className="s-icon"><MapPin size={20} /></div><div><h2>Current location</h2><p>{device.locationOff ? "Location is turned off on the phone." : device.online ? "Updating live." : loc ? "Offline. Showing the last known position." : "No location received yet."}</p></div></div>
          {device.locationOff && <div className="map-note" style={{ position: "static", margin: "0 22px 12px" }}>The user turned location off on this device. Showing the last exact position.</div>}
          {loc ? (
            <>
              <div className="d-map-wrap">
                <LiveMap apiKey={mapsKey} latitude={loc.latitude} longitude={loc.longitude} accuracy={loc.accuracy} mode={mode} onNoStreetView={() => { setMode("satellite"); setNoStreet(true); }} />
                {noStreet && <div className="map-note">No Street View imagery at this location.</div>}
                <div className="map-toggle">
                  <button type="button" className={mode === "satellite" ? "on" : ""} onClick={() => { setNoStreet(false); setMode("satellite"); }}>Satellite</button>
                  <button type="button" className={mode === "map" ? "on" : ""} onClick={() => { setNoStreet(false); setMode("map"); }}>Map</button>
                  <button type="button" className={mode === "street" ? "on" : ""} onClick={() => { setNoStreet(false); setMode("street"); }}>Street View</button>
                </div>
              </div>
              <div className="d-fields">
                <Field label="Place">{loc.placeName ?? "Place name unavailable"}</Field>
                <Field label="Coordinates">{loc.latitude.toFixed(5)}, {loc.longitude.toFixed(5)}</Field>
                <Field label="Accuracy">{loc.accuracy != null ? `±${Math.round(loc.accuracy)} m` : "-"}</Field>
                <Field label="Speed">{loc.speed != null ? `${Math.round(loc.speed * 3.6)} km/h` : "-"}</Field>
                <Field label="Battery">{device.battery != null ? `${device.battery}%` : "-"}</Field>
                <Field label={device.online ? "Last update" : "Last seen"}><span suppressHydrationWarning>{fmt(loc.at)}</span></Field>
              </div>
              <div className="d-actions">
                <a className="btn" target="_blank" rel="noreferrer" href={`https://www.google.com/maps?q=${loc.latitude},${loc.longitude}`}>Open in Google Maps</a>
              </div>
            </>
          ) : (
            <p className="empty" style={{ padding: "8px 22px 22px" }}>
              {device.claimed ? "Waiting for the phone to send its first location." : "Pair the phone using the code on the right."}
            </p>
          )}
        </section>

        <div className="d-col">
          <DeviceChat deviceId={device.id} disabled={!device.claimed} />

          <DeviceMood deviceId={device.id} />

          <DeviceTasks deviceId={device.id} disabled={!device.claimed} />

          <section className="s-card">
            <div className="s-head"><div className="s-icon"><KeyRound size={20} /></div><div><h2>Pairing</h2><p>{device.claimed ? "This device is paired." : "Enter this code in the app."}</p></div></div>
            <div style={{ padding: "6px 22px 18px" }}>
              {device.pairingCode && <PairingCode code={device.pairingCode} expiresAt={device.pairingExpiresAt} baseUrl={baseUrl} />}
              {device.claimed && <p style={{ fontSize: 13, color: "#667085", margin: "0 0 10px" }}>Phone sign-in: {device.loginUsername ? <strong>{device.loginUsername}</strong> : "not set up yet"}</p>}
              {!device.claimed && !device.pairingCode && <p className="empty">The code expired. Generate a new one.</p>}
              <div className="d-actions" style={{ padding: device.pairingCode ? "14px 0 0" : 0 }}>
                <button className="btn" onClick={() => (device.claimed ? setPairOpen(true) : regenerate())}>
                  {device.claimed ? "Pair a different phone" : "New code"}
                </button>
              </div>
              <ConfirmDeleteDialog
                open={pairOpen}
                title="Pair a different phone?"
                description="This disconnects the current phone right away. Enter the new code on the phone you want to track."
                confirmLabel="Generate new code"
                onConfirm={regenerate}
                onClose={() => setPairOpen(false)}
              />
            </div>
          </section>

          <section className="s-card">
            <div className="s-head"><div className="s-icon"><Pencil size={20} /></div><div><h2>Details</h2><p>Rename this device.</p></div></div>
            <div style={{ padding: "6px 22px 18px" }}>
              <label className="field">Device name<input className="s-input" value={name} maxLength={60} onChange={e => { setName(e.target.value); setMsg(null); }} /></label>
              <div className="d-actions" style={{ padding: 0 }}>
                <button className="btn primary" disabled={!dirty || !name.trim()} onClick={save}>Save</button>
                {msg && <span style={{ fontSize: 13, fontWeight: 700, color: msg.type === "ok" ? "#168947" : "#d92d3f" }}>{msg.text}</span>}
              </div>
            </div>
          </section>

          <section className="s-card danger">
            <div className="s-head"><div className="s-icon"><TriangleAlert size={20} /></div><div><h2>Remove device</h2><p>Stops tracking and deletes its location.</p></div></div>
            <div style={{ padding: "6px 22px 20px" }}>
              <button className="btn danger" onClick={() => setDelOpen(true)}>Remove {device.name}</button>
              <ConfirmDeleteDialog
                open={delOpen}
                title={`Remove ${device.name}?`}
                description="The phone is disconnected and its last known location is deleted. This can't be undone."
                confirmLabel="Remove device"
                onConfirm={remove}
                onClose={() => setDelOpen(false)}
              />
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
