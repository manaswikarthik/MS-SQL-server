// ==========================================
// INSURANCE POLICY RENEWAL
// File: mongo_view.js
// ==========================================

// Select database
const database = db.getSiblingDB("InsuranceDB");

// Drop existing view if it exists
database.vw_unresolved_complaints.drop();

// Create view
database.createView(
    "vw_unresolved_complaints",
    "CustomerCommunications",
    [
        {
            $match: {
                type: "Complaint",
                status: "Unresolved"
            }
        },
        {
            $project: {
                _id: 0,
                communicationId: 1,
                customerName: 1,
                policyId: 1,
                subject: 1,
                message: 1,
                status: 1,
                date: 1
            }
        }
    ]
);

// Display unresolved complaints
print("Unresolved Customer Complaints:");

printjson(
    database.vw_unresolved_complaints.find().toArray()
);