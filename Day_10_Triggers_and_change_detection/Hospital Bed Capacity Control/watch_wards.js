const database = db.getSiblingDB("HospitalDB");
const alerts = database.getCollection("ward_alerts");

const changeStream = alerts.watch([
    {
        $match: {
            operationType: "insert",
            "fullDocument.alert_type": "critical"
        }
    }
]);

print("Watching for critical ward alerts...");

while (changeStream.hasNext()) {
    const change = changeStream.next();
    const alert = change.fullDocument;

    print("CRITICAL WARD ALERT!");
    printjson({
        ward: alert.ward,
        time: alert.time
    });
}