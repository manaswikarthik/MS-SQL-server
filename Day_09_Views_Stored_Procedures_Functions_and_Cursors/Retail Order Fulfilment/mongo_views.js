// Connect to RetailOperations database
const database = db.getSiblingDB("RetailOperations");

// Remove existing view if it exists
database.getCollectionInfos({ name: "vw_order_status_summary" }).forEach(() => {
    database.vw_order_status_summary.drop();
});

// Create view to display order counts by status
database.createView(
    "vw_order_status_summary",
    "Orders",
    [
        {
            $group: {
                _id: "$status",
                TotalOrders: { $sum: 1 }
            }
        },
        {
            $project: {
                _id: 0,
                OrderStatus: "$_id",
                TotalOrders: 1
            }
        },
        {
            $sort: { OrderStatus: 1 }
        }
    ]
);

// Display view results
print("Order Status Summary:");
printjson(database.vw_order_status_summary.find().toArray());