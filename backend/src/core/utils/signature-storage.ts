import path from "node:path";
import { mkdir, access } from "node:fs/promises";
import { AppError } from "../exceptions/app-error.js";

export const uploadRoot = path.resolve(process.cwd(), "uploads");

export function getSignatureDirectory(userId: string) {
    return path.join(uploadRoot, "signatures", userId);
}

export async function ensureSignatureDirectory(userId: string) {
    await mkdir(getSignatureDirectory(userId), { recursive: true });
}

export async function verifySignaturePath(
    signaturePath: string,
    userId: string
) {
    const prefix = `signatures/${userId}/`;
    const filename = signaturePath.startsWith(prefix)
        ? signaturePath.slice(prefix.length)
        : "";

    if (!/^[a-f0-9-]{36}\.(png|jpg|jpeg|webp)$/i.test(filename)) {
        throw new AppError(400, "Invalid signature path");
    }

    const absolutePath = path.join(getSignatureDirectory(userId), filename);

    try {
        await access(absolutePath);
    } catch {
        throw new AppError(400, "Signature image not found. Upload it before syncing.");
    }
}