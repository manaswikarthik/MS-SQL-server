require("dotenv").config();

const uri = process.env.MONGODB_URI;

console.log("========== CONNECTION CHECK ==========");

console.log("URI loaded:", !!uri);

console.log(
    "Starts correctly:",
    uri?.startsWith("mongodb+srv://")
);

console.log("URI length:", uri?.length);

console.log("First 15 characters:", uri?.substring(0, 15));

console.log("======================================");