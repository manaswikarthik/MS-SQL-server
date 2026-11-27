
require("dotenv").config();

const { MongoClient } = require("mongodb");

const client = new MongoClient(process.env.MONGODB_URI);

// Function to reserve stock
async function reserveStock(productID, quantity) {

    try {

        const db = client.db("RetailDB");

        const products = db.collection("Products");

        // Atomic stock update using $inc
        const result = await products.updateOne(
            {
                _id: productID,
                stock: { $gte: quantity }
            },
            {
                $inc: {
                    stock: -quantity
                }
            }
        );

        if (result.modifiedCount === 1) {

            console.log("Stock reserved successfully!");

        } else {

            console.log("Insufficient stock or product not found.");

        }

    } catch (error) {

        console.log("Error: " + error.message);

    }
}

// Main function
async function main() {

    try {

        await client.connect();

        console.log("Connected to MongoDB successfully!");

        // Successful reservation
        await reserveStock(101, 2);

        // Insufficient stock test
        await reserveStock(103, 100);

    } catch (error) {

        console.log("MongoDB Error: " + error.message);

    } finally {

        await client.close();

        console.log("MongoDB connection closed.");

    }
}

main();
