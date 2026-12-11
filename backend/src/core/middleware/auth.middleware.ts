
import type { RequestHandler } from "express";
import jwt from "jsonwebtoken";

import { env } from "../../config/env.js";
import { AppError } from "../exceptions/app-error.js";
import { getCurrentUser } from "../../modules/authentication/services.js";

export const authenticate: RequestHandler = async (req, _res, next) => {
    try {
        const header = req.headers.authorization;

        if (!header?.startsWith("Bearer ")) {
            throw new AppError(401, "Authentication token required");
        }

        const token = header.slice(7);
        const payload = jwt.verify(token, env.jwtAccessSecret);

        if (typeof payload === "string" || !payload.sub) {
            throw new AppError(401, "Invalid authentication token");
        }

        const user = await getCurrentUser(payload.sub);

        req.user = {
            id: user.id,
            role: user.role,
        };

        next();
    } catch (error) {
        next(
            error instanceof AppError
                ? error
                : new AppError(401, "Invalid or expired access token"),
        );
    }
};

export function authorize(...roles: ("ADMIN" | "DELIVERY_PARTNER")[]): RequestHandler {
    return (req, _res, next) => {
        if (!req.user) {
            return next(new AppError(401, "Authentication required"));
        }

        if (!roles.includes(req.user.role)) {
            return next(new AppError(403, "You do not have permission"));
        }

        next();
    };
}
