import type { RequestHandler } from "express";
import { z } from "zod";
import {
    createDeliveryPartner,
    getDeliveryPartners,
    updateDeliveryPartnerStatus,
} from "./services.js";
import {
    createUserSchema,
    updateUserStatusSchema,
} from "./serializers.js";

export const createUserView: RequestHandler = async (req, res) => {
    const data = createUserSchema.parse(req.body);
    const user = await createDeliveryPartner(data);

    res.status(201).json({
        success: true,
        message: "Delivery partner created successfully",
        data: user,
    });
};

export const getUsersView: RequestHandler = async (_req, res) => {
    const users = await getDeliveryPartners();

    res.status(200).json({
        success: true,
        data: users,
    });
};

export const updateUserStatusView: RequestHandler = async (req, res) => {
    const { isActive } = updateUserStatusSchema.parse(req.body);
    const userId = z.string().uuid().parse(req.params.id);

    const result = await updateDeliveryPartnerStatus(userId, isActive);

    res.status(200).json({
        success: true,
        data: result,
    });
};