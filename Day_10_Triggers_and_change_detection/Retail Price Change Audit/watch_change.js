// MongoDB Change Stream - Fraud Alerts

const database = db.getSiblingDB("BankDB");

const alerts = database.getCollection("fraud_alerts");

// Watch INSERT events
const changeStream = alerts.watch([
    {
        $match: {
            operationType: "insert"
        }
    }
]);

print("Watching Fraud Alerts...");

while (changeStream.hasNext()) {

    const change = changeStream.next();

    print("NEW FRAUD ALERT DETECTED!");

    printjson({
        alertId: change.documentKey._id,
        alertDetails: change.fullDocument,
        timestamp: change.clusterTime
    });
}