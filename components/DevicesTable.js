"use client";
import { Battery, Search, Smartphone } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import TimeAgo from "./TimeAgo";

const FILTERS = [
  { key: "all", label: "All" },
  { key: "online", label: "Online" },
  { key: "offline", label: "Offline" },
  { key: "pending", label: "Pending" },
];

function state(d) {
  if (!d.claimed) return d.pairingCode ? "pending" : "offline";
  return d.online ? "online" : "offline";
}

export default function DevicesTable({ devices }) {
  const [q, setQ] = useState("");
  const [filter, setFilter] = useState("all");

  const counts = {
    all: devices.length,
    online: devices.filter(d => d.online).length,
    offline: devices.filter(d => d.claimed && !d.online).length,
    pending: devices.filter(d => !d.claimed).length,
  };

  const shown = devices.filter(d => {
    if (filter === "online" && !d.online) return false;
    if (filter === "offline" && !(d.claimed && !d.online)) return false;
    if (filter === "pending" && d.claimed) return false;
    return (d.name + " " + (d.model ?? "")).toLowerCase().includes(q.toLowerCase());
  });

  return (
    <>
      <div className="toolbar">
        <div className="search">
          <span><Search size={16} /></span>
          <input placeholder="Search devices..." value={q} onChange={e => setQ(e.target.value)} />
        </div>
        <div className="chips">
          {FILTERS.map(f => (
            <button key={f.key} type="button" className={"chip" + (filter === f.key ? " on" : "")} onClick={() => setFilter(f.key)}>
              {f.label}<small>{counts[f.key]}</small>
            </button>
          ))}
        </div>
      </div>

      <section className="table-card">
        <table>
          <thead><tr><th>Device</th><th>Status</th><th>Location</th><th>Battery</th></tr></thead>
          <tbody>
            {shown.map(d => {
              const s = state(d);
              return (
                <tr key={d.id}>
                  <td>
                    <div className="member">
                      <span className="avatar"><Smartphone size={16} /></span>
                      <div className="person-cell">
                        <Link href={`/devices/${d.id}`} style={{ color: "inherit", textDecoration: "none" }}><strong>{d.name}</strong></Link>
                        <small>{d.model ?? "Not paired yet"}</small>
                      </div>
                    </div>
                  </td>
                  <td>
                    <span className={"status-pill " + (s === "online" ? "live" : s === "pending" ? "bad" : "off")}>
                      {s === "online" ? "Online" : s === "pending" ? "Pending" : "Offline"}
                    </span>
                  </td>
                  <td className="location-cell">
                    {d.location
                      ? (<>{d.location.placeName ?? "Place name unavailable"}<br />{d.locationOff && <small style={{ color: "#c0392b", fontWeight: 700 }}>Location turned off by user &middot; </small>}<small>{d.online ? "" : <>Last seen <TimeAgo iso={d.location.at} /> &middot; </>}{d.location.latitude.toFixed(5)}, {d.location.longitude.toFixed(5)}</small></>)
                      : d.pairingCode
                        ? <span className="pair-code small">{d.pairingCode}</span>
                        : <span className="empty">{d.claimed ? "No location yet" : "Code expired"}</span>}
                  </td>
                  <td>{d.battery != null ? <span className="batt"><Battery size={15} /> {d.battery}%</span> : <span className="empty">-</span>}</td>
                </tr>
              );
            })}
            {shown.length === 0 && (
              <tr><td colSpan={4}><div className="empty-state">{devices.length === 0 ? "No devices yet. Add one to get a pairing code." : "No devices match."}</div></td></tr>
            )}
          </tbody>
        </table>
      </section>
    </>
  );
}
