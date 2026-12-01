// ============================================================================
// File: nosql/mongo_diagnostics.js
// Purpose: Hybrid Polyglot Extension - Semi-Structured Ticket Telemetry & Logs
// Run: mongosh it_helpdesk_logs nosql/mongo_diagnostics.js
// ============================================================================

db.diagnostic_snapshots.drop();

db.diagnostic_snapshots.insertMany([
  {
    ticket_code: "INC-2026-1001",
    asset_tag: "KRMU-NOC-RTR02",
    captured_at: new Date("2026-11-28T09:20:00Z"),
    telemetry: {
      packet_loss_pct: 18.4,
      avg_rtt_ms: 412,
      wifi_channel: 6,
      overlapping_aps: ["AP-BLOCKA-01", "AP-BLOCKA-04"]
    },
    tags: ["wifi", "rf-interference", "block-a"]
  },
  {
    ticket_code: "INC-2026-1003",
    asset_tag: "KRMU-EXAM-SRV01",
    captured_at: new Date("2026-11-29T11:05:00Z"),
    telemetry: {
      cpu_load_pct: 94.2,
      innodb_deadlocks_per_min: 14,
      slow_query_sample: "UPDATE exam_submissions SET marks = ? WHERE student_id = ?"
    },
    tags: ["mysql", "deadlock", "exam-server"]
  }
]);

db.diagnostic_snapshots.createIndex({ ticket_code: 1 });
db.diagnostic_snapshots.createIndex({ tags: 1 });

print("--- High Severity Telemetry (>10% Packet Loss or >85% CPU) ---");
printjson(
  db.diagnostic_snapshots.find({
    $or: [
      { "telemetry.packet_loss_pct": { $gt: 10 } },
      { "telemetry.cpu_load_pct": { $gt: 85 } }
    ]
  }).toArray()
);
