import type { RequestHandler } from "express";
import { z } from "zod";
import {
    createDelivery,
    getDeliveries,
    getDeliveryById,
    assignDelivery,
    getDeliveryProof
} from "./services.js";
import {
    createDeliverySchema,
    assignDeliverySchema,
} from "./serializers.js";

import path from "node:path";
import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import { uploadRoot } from "../../core/utils/signature-storage.js";
import { AppError } from "../../core/exceptions/app-error.js";

export const createDeliveryView: RequestHandler = async (req, res) => {
    const data = createDeliverySchema.parse(req.body);
    const delivery = await createDelivery(data, req.user!.id);

    res.status(201).json({
        success: true,
        message: "Delivery created successfully",
        data: delivery,
    });
};

export const getDeliveriesView: RequestHandler = async (req, res) => {
    const date = z.string()
        .regex(/^\d{4}-\d{2}-\d{2}$/)
        .optional()
        .parse(req.query.date);

    const deliveries = await getDeliveries(req.user!, date);

    res.status(200).json({
        success: true,
        data: deliveries,
    });
};

export const getDeliveryView: RequestHandler = async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const delivery = await getDeliveryById(id, req.user!);

    res.status(200).json({
        success: true,
        data: delivery,
    });
};

export const assignDeliveryView: RequestHandler = async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const data = assignDeliverySchema.parse(req.body);
    const delivery = await assignDelivery(id, data);

    res.status(200).json({
        success: true,
        message: "Delivery assignment updated successfully",
        data: delivery,
    });
};

export const getDeliveryProofView: RequestHandler = async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const proof = await getDeliveryProof(id);

    res.status(200).json({
        success: true,
        data: proof,
    });
};

export const getDeliverySignatureView: RequestHandler = async (req, res, next) => {
    try {
        const id = z.string().uuid().parse(req.params.id);
        const proof = await getDeliveryProof(id);

        const signaturePath = proof.signaturePath;

        const match = /^signatures\/([a-f0-9-]{36})\/([a-f0-9-]{36}\.(png|jpg|jpeg|webp))$/i.exec(signaturePath);

        if (!match || match[1] !== proof.recordedBy) {
            throw new AppError(404, "Signature not found");
        }

        const absolutePath = path.join(uploadRoot, "signatures", match[1], match[2]);

        await stat(absolutePath);

        const contentTypes: Record<string, string> = {
            png: "image/png",
            jpg: "image/jpeg",
            jpeg: "image/jpeg",
            webp: "image/webp",
        };

        res.setHeader("Content-Type", contentTypes[match[3].toLowerCase()]);
        res.setHeader("Cache-Control", "private, no-store");

        createReadStream(absolutePath).pipe(res);
    } catch (error) {
        next(error);
    }
};