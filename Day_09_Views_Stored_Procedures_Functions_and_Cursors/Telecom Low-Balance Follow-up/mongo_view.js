// ==========================================
// TELECOM PREPAID SUBSCRIBER NOTIFICATION
// File: mongo_view.js
// ==========================================

// Select database
const database = db.getSiblingDB("TelecomDB");

// Drop existing view if it exists
database.vw_unread_notifications.drop();

// Create view
database.createView(
    "vw_unread_notifications",
    "NotificationLog",
    [
        {
            $match: {
                isRead: false
            }
        },
        {
            $group: {
                _id: "$subscriberId",
                UnreadCount: {
                    $sum: 1
                }
            }
        },
        {
            $project: {
                _id: 0,
                SubscriberID: "$_id",
                UnreadCount: 1
            }
        },
        {
            $sort: {
                SubscriberID: 1
            }
        }
    ]
);

// Display view results
print("Unread Notification Count Per Subscriber:");

printjson(
    database.vw_unread_notifications.find().toArray()
);