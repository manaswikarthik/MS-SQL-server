
require("dotenv").config();

const { MongoClient } = require("mongodb");

const client = new MongoClient(process.env.MONGODB_URI);

async function bookSeat(passengerName, flightID, seatID, fare) {

    const session = client.startSession();

    try {

        await session.withTransaction(async () => {

            const db = client.db("AirlineDB");

            const seats = db.collection("Seats");
            const bookings = db.collection("Bookings");

            // Check and update seat availability
            const result = await seats.updateOne(
                {
                    _id: seatID,
                    flightID: flightID,
                    status: "AVAILABLE"
                },
                {
                    $set: {
                        status: "BOOKED",
                        passengerName: passengerName
                    }
                },
                { session }
            );

            if (result.modifiedCount !== 1) {
                throw new Error("Seat is already booked or unavailable");
            }

            // Insert booking details
            await bookings.insertOne(
                {
                    passengerName: passengerName,
                    flightID: flightID,
                    seatID: seatID,
                    fare: fare,
                    bookingDate: new Date()
                },
                { session }
            );

            console.log("Booking successful for " + passengerName);

        });

    } catch (error) {

        console.log("Booking failed for " + passengerName + ": " + error.message);

    } finally {

        await session.endSession();

    }
}

async function main() {

    try {

        await client.connect();

        console.log("Connected to MongoDB successfully!");

        await bookSeat("Asha", 1001, 101, 5000);

        await bookSeat("Ravi", 1001, 101, 5000);

    } catch (error) {

        console.log("MongoDB Error: " + error.message);

    } finally {

        await client.close();

        console.log("MongoDB connection closed.");

    }
}

main();