// ==========================================
// BANK FUNDS TRANSFER USING MONGODB
// ==========================================

require("dotenv").config();

const { MongoClient } = require("mongodb");

const uri = process.env.MONGODB_URI;

if (!uri || !uri.startsWith("mongodb+srv://")) {
    throw new Error("Invalid MongoDB Atlas connection string. Check .env file.");
}

const client = new MongoClient(uri);

// ==========================================
// TRANSFER FUNCTION
// ==========================================

async function transferMoney() {

    const session = client.startSession();

    try {

        await client.connect();

        console.log("MongoDB Atlas Connected Successfully!");

        const db = client.db("BankDB");

        const accounts = db.collection("Accounts");
        const transactions = db.collection("Transactions");

        // Transfer details
        const fromAccount = 101;
        const toAccount = 102;
        const amount = 500;

        // ==================================
        // START TRANSACTION
        // ==================================

        await session.withTransaction(async () => {

            // Validate source account
            const source = await accounts.findOne(
                {
                    _id: fromAccount,
                    status: "ACTIVE",
                    balance: { $gte: amount }
                },
                { session }
            );

            if (!source) {
                throw new Error(
                    "Source account inactive or insufficient balance"
                );
            }

            // Validate destination account
            const destination = await accounts.findOne(
                {
                    _id: toAccount,
                    status: "ACTIVE"
                },
                { session }
            );

            if (!destination) {
                throw new Error("Destination account inactive");
            }

            // Debit source account
            const debit = await accounts.updateOne(
                {
                    _id: fromAccount,
                    status: "ACTIVE",
                    balance: { $gte: amount }
                },
                {
                    $inc: { balance: -amount }
                },
                { session }
            );

            if (debit.modifiedCount !== 1) {
                throw new Error("Debit operation failed");
            }

            // Credit destination account
            const credit = await accounts.updateOne(
                {
                    _id: toAccount,
                    status: "ACTIVE"
                },
                {
                    $inc: { balance: amount }
                },
                { session }
            );

            if (credit.modifiedCount !== 1) {
                throw new Error("Credit operation failed");
            }

            // Insert transaction record
            await transactions.insertOne(
                {
                    fromAccount: fromAccount,
                    toAccount: toAccount,
                    amount: amount,
                    type: "TRANSFER",
                    status: "SUCCESS",
                    date: new Date()
                },
                { session }
            );

        }, {
            readConcern: { level: "snapshot" },
            writeConcern: { w: "majority" },
            readPreference: "primary"
        });

        // ==================================
        // SUCCESS MESSAGE
        // ==================================

        console.log("\n================================");
        console.log("     TRANSFER SUCCESSFUL!");
        console.log("================================");

        console.log("From Account:", fromAccount);
        console.log("To Account:", toAccount);
        console.log("Transfer Amount: Rs.", amount);

        // ==================================
        // DISPLAY UPDATED BALANCES
        // ==================================

        const updatedAccounts = await accounts.find().toArray();

        console.log("\nUPDATED ACCOUNT BALANCES:");

        console.table(
            updatedAccounts.map(account => ({
                AccountID: account._id,
                Name: account.accountName,
                Balance: account.balance,
                Status: account.status
            }))
        );

        console.log("Transaction record inserted successfully!");

    } catch (error) {

        console.error("\nTRANSACTION FAILED:", error.message);

        console.log("All transaction changes have been aborted.");

    } finally {

        await session.endSession();
        await client.close();

    }
}

// Execute transfer
transferMoney();