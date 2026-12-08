"use client";
import { Smile } from "lucide-react";
import { useEffect, useState } from "react";

const FACES = ["", "😞", "😕", "😐", "🙂", "😄"];
const LABELS = ["", "Very low", "Low", "Okay", "Good", "Great"];

export default function DeviceMood({ deviceId }) {
  const [moods, setMoods] = useState([]);

  useEffect(() => {
    const load = () => fetch(`/api/devices/${deviceId}/mood`, { cache: "no-store" }).then(r => r.ok ? r.json() : null).then(d => d && setMoods(d.moods)).catch(() => {});
    load();
    const t = setInterval(load, 30000);
    return () => clearInterval(t);
  }, [deviceId]);

  const latest = moods[0];
  return (
    <section className="s-card">
      <div className="s-head"><div className="s-icon"><Smile size={20} /></div><div><h2>Mood check-in</h2><p>{latest ? `${latest.day}: ${LABELS[latest.mood]}` : "No check-ins yet."}</p></div></div>
      {moods.length > 0 && (
        <div className="mood-row">
          {[...moods].reverse().map(m => (
            <div key={m.day} className="mood-day" title={`${m.day}: ${LABELS[m.mood]}`}>
              <span>{FACES[m.mood]}</span>
              <small>{m.day.slice(5)}</small>
            </div>
          ))}
        </div>
      )}
    </section>
  );
}
