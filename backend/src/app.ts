
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { ZodError } from "zod";
import type { ErrorRequestHandler } from "express";
import multer from "multer";

import authRoutes from "./modules/authentication/urls.js";
import userRoutes from "./modules/users/urls.js";
import householdRoutes from "./modules/households/urls.js";
import deliveryRoutes from "./modules/deliveries/urls.js";
import synchronizationRoutes from "./modules/synchronization/urls.js";
import summaryRoutes from "./modules/summary/urls.js";
import { AppError } from "./core/exceptions/app-error.js";

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json({ limit: "1mb" }));


app.get("/api/health", (_req, res) => {
    res.status(200).json({
        success: true,
        message: "Amaanah Delivery System API is running",
    });
});

app.use("/api/auth", authRoutes);
app.use("/api/users", userRoutes);
app.use("/api/households", householdRoutes);
app.use("/api/deliveries", deliveryRoutes);
app.use("/api/sync", synchronizationRoutes);
app.use("/api/summary", summaryRoutes);

app.use((_req, res) => {
    res.status(404).json({
        success: false,
        message: "Route not found",
    });
});

const errorHandler: ErrorRequestHandler = (error, _req, res, _next) => {
    if (error instanceof ZodError) {
        res.status(400).json({
            success: false,
            message: "Validation failed",
            errors: error.issues,
        });
        return;
    }

    if (error instanceof AppError) {
        res.status(error.statusCode).json({
            success: false,
            message: error.message,
        });
        return;
    }

    if (error instanceof multer.MulterError) {
        const statusCode = error.code === "LIMIT_FILE_SIZE" ? 413 : 400;

        res.status(statusCode).json({
            success: false,
            message: error.code === "LIMIT_FILE_SIZE"
                ? "Signature image exceeds the 5 MB limit"
                : error.message,
        });
        return;
    }

    console.error(error);

    res.status(500).json({
        success: false,
        message: "Internal server error",
    });
};

app.use(errorHandler);

export default app;
