"use client";
import { Check, Copy } from "lucide-react";
import { useEffect, useState } from "react";

// One-time pairing code + the server address to type into the phone app.
export default function PairingCode({ code, expiresAt, baseUrl }) {
  const [server, setServer] = useState(baseUrl || "");
  const [now, setNow] = useState(null);
  const [copied, setCopied] = useState("");

  useEffect(() => {
    if (!baseUrl) setServer(window.location.origin);
    setNow(Date.now());
    const t = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(t);
  }, [baseUrl]);

  const left = now === null ? null : new Date(expiresAt).getTime() - now;
  const expired = left !== null && left <= 0;
  const mm = left === null ? "" : `${Math.floor(Math.max(0, left) / 60000)}:${String(Math.floor((Math.max(0, left) % 60000) / 1000)).padStart(2, "0")}`;
  const local = /localhost|127\.0\.0\.1/.test(server);

  async function copy(key, text) {
    await navigator.clipboard.writeText(text);
    setCopied(key);
    setTimeout(() => setCopied(""), 1400);
  }

  return (
    <div className="pair-box">
      <div className="pair-row">
        <span className="pair-label">Pairing code</span>
        <div className="pair-line">
          <strong className={"pair-code" + (expired ? " dead" : "")}>{code}</strong>
          <button type="button" className="icon-btn" title="Copy code" onClick={() => copy("code", code.replace("-", ""))}>
            {copied === "code" ? <Check size={16} /> : <Copy size={16} />}
          </button>
        </div>
        <small>{left === null ? " " : expired ? "Expired. Generate a new code." : `Expires in ${mm}`}</small>
      </div>
      <div className="pair-row">
        <span className="pair-label">Server address</span>
        <div className="pair-line">
          <strong className="pair-server">{server}</strong>
          <button type="button" className="icon-btn" title="Copy address" onClick={() => copy("srv", server)}>
            {copied === "srv" ? <Check size={16} /> : <Copy size={16} />}
          </button>
        </div>
        {local && <small className="pair-warn">A phone can&apos;t reach &quot;localhost&quot;. Use this computer&apos;s network address, or your deployed URL.</small>}
      </div>
      <p className="pair-help">Open the Ahantu app on the phone, enter both, and tap Connect.</p>
    </div>
  );
}
