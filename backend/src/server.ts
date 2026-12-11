import app from "./app.js";
import { env } from "./config/env.js";
import { prisma } from "./config/database.js";

async function startServer() {
    try {
        await prisma.$connect();

        console.log("Database connected successfully");

        const server = app.listen(env.port, () => {
            console.log(`Server running on port ${env.port}`);
        });

        const shutdown = async () => {
            console.log("Shutting down server...");

            server.close(async () => {
                await prisma.$disconnect();
                process.exit(0);
            });
        };

        process.on("SIGINT", shutdown);
        process.on("SIGTERM", shutdown);
    } catch (error) {
        console.error("Failed to start server:", error);
        await prisma.$disconnect();
        process.exit(1);
    }
}

startServer();