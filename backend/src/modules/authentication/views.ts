
import type { RequestHandler } from "express";

import {
    setupAdmin,
    login,
    refreshTokens,
    logout,
    getCurrentUser,
} from "./services.js";

import {
    setupAdminSchema,
    loginSchema,
    refreshSchema,
} from "./serializers.js";

export const setupAdminView: RequestHandler = async (req, res) => {
    const data = setupAdminSchema.parse(req.body);
    const user = await setupAdmin(data);

    res.status(201).json({
        success: true,
        message: "Admin account created successfully",
        data: user,
    });
};

export const loginView: RequestHandler = async (req, res) => {
    const data = loginSchema.parse(req.body);
    const result = await login(data.email, data.password);

    res.status(200).json({
        success: true,
        message: "Login successful",
        data: result,
    });
};

export const refreshView: RequestHandler = async (req, res) => {
    const { refreshToken } = refreshSchema.parse(req.body);
    const result = await refreshTokens(refreshToken);

    res.status(200).json({
        success: true,
        message: "Tokens refreshed successfully",
        data: result,
    });
};

export const logoutView: RequestHandler = async (req, res) => {
    const { refreshToken } = refreshSchema.parse(req.body);
    const result = await logout(refreshToken);

    res.status(200).json({
        success: true,
        data: result,
    });
};

export const currentUserView: RequestHandler = async (req, res) => {
    const user = await getCurrentUser(req.user!.id);

    res.status(200).json({
        success: true,
        data: user,
    });
};
