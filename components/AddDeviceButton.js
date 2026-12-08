"use client";
import { Smartphone, X } from "lucide-react";
import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import PairingCode from "./PairingCode";

export default function AddDeviceButton({ baseUrl }) {
  const dialog = useRef(null);
  const router = useRouter();
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [created, setCreated] = useState(null);

  async function submit(e) {
    e.preventDefault();
    const data = Object.fromEntries(new FormData(e.currentTarget));
    setBusy(true);
    setError("");
    const res = await fetch("/api/devices", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(data),
    });
    const body = await res.json().catch(() => ({}));
    setBusy(false);
    if (!res.ok) return setError(body.error || "Could not add device.");
    setCreated(body.device);
    router.refresh();
  }

  function close() {
    dialog.current.close();
    setCreated(null);
    setError("");
  }

  return (
    <>
      <button className="btn primary" onClick={() => dialog.current.showModal()}><Smartphone size={16} />Add device</button>
      <dialog ref={dialog} onClose={() => { setCreated(null); setError(""); }}>
        <div className="dialog-head"><h2>{created ? "Pair the phone" : "Add device"}</h2><button className="icon-btn" type="button" onClick={close}><X size={18} /></button></div>
        {created ? (
          <>
            <div className="dialog-body">
              <PairingCode code={created.pairingCode} expiresAt={created.pairingExpiresAt} baseUrl={baseUrl} />
            </div>
            <div className="dialog-actions"><button className="btn primary" type="button" onClick={close}>Done</button></div>
          </>
        ) : (
          <form onSubmit={submit}>
            <div className="dialog-body">
              <label className="field">Device name<input name="name" required maxLength={60} placeholder="e.g. Mum's phone" autoFocus /></label>
              {error && <p className="error" style={{ marginTop: 12 }}>{error}</p>}
            </div>
            <div className="dialog-actions">
              <button className="btn" type="button" onClick={close}>Cancel</button>
              <button className="btn primary" type="submit" disabled={busy}>Continue</button>
            </div>
          </form>
        )}
      </dialog>
    </>
  );
}
