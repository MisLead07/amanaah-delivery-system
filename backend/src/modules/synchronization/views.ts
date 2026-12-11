import { z } from "zod";

import type { RequestHandler } from "express";
import { syncOperationSchema } from "./serializers.js";
import { syncDeliveryOperation } from "./services.js";
import { getSyncOperations, getSyncOperationById } from "./services.js";

export const syncDeliveryView: RequestHandler = async (req, res) => {
    const data = syncOperationSchema.parse(req.body);

    const result = await syncDeliveryOperation(data, req.user!.id);

    res.status(200).json(result);
};

export const getSyncOperationsView: RequestHandler = async (req, res) => {
    const filters = z.object({
        deliveryId: z.string().uuid().optional(),
        performedBy: z.string().uuid().optional(),
        operationType: z.enum(["MARK_DELIVERED", "MARK_FAILED"]).optional(),
    }).parse(req.query);

    const records = await getSyncOperations(filters);

    res.status(200).json({
        success: true,
        data: records,
    });
};

export const getSyncOperationView: RequestHandler = async (req, res) => {
    const operationId = z.string().uuid().parse(req.params.operationId);

    const record = await getSyncOperationById(operationId);

    res.status(200).json({
        success: true,
        data: record,
    });
};