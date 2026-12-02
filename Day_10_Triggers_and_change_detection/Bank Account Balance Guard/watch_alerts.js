// Watch every INSERT event in the fraud_alerts collection.
// Run with mongosh connected to the target replica set or sharded cluster:
// mongosh "YOUR_CONNECTION_STRING" --file watch_alerts.js

const alerts = db.getCollection("fraud_alerts");

const stream = alerts.watch(
  [{ $match: { operationType: "insert" } }],
  { fullDocument: "default" }
);

print("Watching fraud_alerts for new fraud alerts. Press Ctrl+C to stop.");

while (stream.hasNext()) {
  const event = stream.next();
  print("NEW FRAUD ALERT:");
  printjson({
    alertId: event.documentKey._id,
    alert: event.fullDocument,
    clusterTime: event.clusterTime
  });
}
