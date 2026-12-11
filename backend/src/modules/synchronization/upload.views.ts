import type { RequestHandler } from "express";
import { AppError } from "../../core/exceptions/app-error.js";

export const uploadSignatureView: RequestHandler = async (req, res) => {
    if (!req.file) {
        throw new AppError(400, "Signature image is required");
    }

    const signaturePath =
        `signatures/${req.user!.id}/${req.file.filename}`;

    res.status(201).json({
        success: true,
        message: "Signature uploaded successfully",
        data: {
            signaturePath,
            originalName: req.file.originalname,
            size: req.file.size,
        },
    });
};