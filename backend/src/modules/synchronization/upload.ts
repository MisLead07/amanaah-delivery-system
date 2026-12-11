import multer from "multer";
import { randomUUID } from "node:crypto";
import { ensureSignatureDirectory, getSignatureDirectory } from "../../core/utils/signature-storage.js";
import { AppError } from "../../core/exceptions/app-error.js";

const extensions: Record<string, string> = {
    "image/png": ".png",
    "image/jpeg": ".jpg",
    "image/webp": ".webp",
};

const storage = multer.diskStorage({
    destination: (req, _file, callback) => {
        const userId = req.user!.id;

        ensureSignatureDirectory(userId)
            .then(() => callback(null, getSignatureDirectory(userId)))
            .catch(error => callback(error as Error, ""));
    },

    filename: (_req, file, callback) => {
        callback(null, `${randomUUID()}${extensions[file.mimetype]}`);
    },
});

export const uploadSignature = multer({
    storage,
    limits: {
        fileSize: 5 * 1024 * 1024,
        files: 1,
    },
    fileFilter: (_req, file, callback) => {
        if (!extensions[file.mimetype]) {
            callback(new AppError(400, "Only PNG, JPEG and WebP signature images are allowed"));
            return;
        }

        callback(null, true);
    },
});