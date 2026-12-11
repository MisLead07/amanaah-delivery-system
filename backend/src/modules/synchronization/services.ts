import { prisma } from "../../config/database.js";
import { AppError } from "../../core/exceptions/app-error.js";
import type { SyncOperationInput } from "./serializers.js";
import { verifySignaturePath } from "../../core/utils/signature-storage.js";

function toJson(value: unknown) {
    return JSON.parse(JSON.stringify(value));
}

function isPrismaError(error: unknown, code: string) {
    return (
        typeof error === "object" &&
        error !== null &&
        "code" in error &&
        error.code === code
    );
}

async function replayOperation(
    operationId: string,
    performedBy: string,
    data: SyncOperationInput
) {
    const existing = await prisma.syncOperation.findUnique({
        where: { operationId },
    });

    if (!existing) return null;

    if (
        existing.performedBy !== performedBy ||
        existing.deliveryId !== data.deliveryId ||
        JSON.stringify(existing.requestPayload) !== JSON.stringify(data)
    ) {
        throw new AppError(409, "Operation ID already used for another request");
    }

    if (!existing.responsePayload) {
        throw new AppError(409, "Previous operation has no stored response");
    }

    return existing.responsePayload;
}

export async function syncDeliveryOperation(
    data: SyncOperationInput,
    performedBy: string
) {
    const previous = await replayOperation(
        data.operationId,
        performedBy,
        data
    );

    if (previous) return previous;

    if (data.operationType === "MARK_DELIVERED") {
        await verifySignaturePath(data.signaturePath, performedBy);
    }

    try {
        return await prisma.$transaction(async (tx) => {
            const existing = await tx.syncOperation.findUnique({
                where: { operationId: data.operationId },
            });

            if (existing) {
                if (
                    existing.performedBy !== performedBy ||
                    existing.deliveryId !== data.deliveryId ||
                    JSON.stringify(existing.requestPayload) !== JSON.stringify(data)
                ) {
                    throw new AppError(409, "Operation ID already used for another request");
                }

                if (!existing.responsePayload) {
                    throw new AppError(409, "Previous operation has no stored response");
                }

                return existing.responsePayload;
            }

            const delivery = await tx.delivery.findUnique({
                where: { id: data.deliveryId },
            });

            if (!delivery) {
                throw new AppError(404, "Delivery not found");
            }

            if (delivery.assignedTo !== performedBy) {
                throw new AppError(403, "This delivery is not assigned to you");
            }

            if (delivery.status !== "PENDING") {
                throw new AppError(409, "Delivery has already been completed");
            }

            if (data.operationType === "MARK_DELIVERED") {
                const household = await tx.household.findFirst({
                    where: {
                        id: delivery.householdId,
                        qrToken: data.qrToken,
                    },
                    select: { id: true },
                });

                if (!household) {
                    throw new AppError(400, "Invalid household QR code for this delivery");
                }
            }

            const recordedAt = new Date(data.recordedAt);

            const updated = await tx.delivery.updateMany({
                where: {
                    id: delivery.id,
                    assignedTo: performedBy,
                    status: "PENDING",
                },
                data: {
                    status: data.operationType === "MARK_DELIVERED"
                        ? "DELIVERED"
                        : "FAILED",
                    failureReason: data.operationType === "MARK_FAILED"
                        ? data.failureReason
                        : null,
                    completedAt: recordedAt,
                },
            });

            if (updated.count !== 1) {
                throw new AppError(409, "Delivery has already been processed");
            }

            if (data.operationType === "MARK_DELIVERED") {
                await tx.deliveryProof.create({
                    data: {
                        deliveryId: delivery.id,
                        recordedBy: performedBy,
                        scannedItsId: data.scannedItsId,
                        latitude: data.latitude,
                        longitude: data.longitude,
                        recordedAt,
                        signaturePath: data.signaturePath,
                    },
                });
            }

            const response = {
                success: true,
                message: data.operationType === "MARK_DELIVERED"
                    ? "Delivery marked as delivered"
                    : "Delivery marked as failed",
                data: {
                    deliveryId: delivery.id,
                    status: data.operationType === "MARK_DELIVERED"
                        ? "DELIVERED"
                        : "FAILED",
                    recordedAt: data.recordedAt,
                },
            };

            await tx.syncOperation.create({
                data: {
                    operationId: data.operationId,
                    deliveryId: delivery.id,
                    performedBy,
                    operationType: data.operationType,
                    requestPayload: toJson(data),
                    responsePayload: toJson(response),
                    processedAt: new Date(),
                },
            });

            return response;
        });
    } catch (error) {
        if (isPrismaError(error, "P2002")) {
            const result = await replayOperation(
                data.operationId,
                performedBy,
                data
            );

            if (result) return result;
        }

        throw error;
    }
}

export async function getSyncOperations(filters: {
    deliveryId?: string;
    performedBy?: string;
    operationType?: "MARK_DELIVERED" | "MARK_FAILED";
}) {
    return prisma.syncOperation.findMany({
        where: {
            ...(filters.deliveryId ? { deliveryId: filters.deliveryId } : {}),
            ...(filters.performedBy ? { performedBy: filters.performedBy } : {}),
            ...(filters.operationType ? { operationType: filters.operationType } : {}),
        },
        include: {
            delivery: {
                select: {
                    id: true,
                    courierCode: true,
                    status: true,
                    household: {
                        select: {
                            householdName: true,
                        },
                    },
                },
            },
            performer: {
                select: {
                    id: true,
                    fullName: true,
                },
            },
        },
        orderBy: { createdAt: "desc" },
    });
}

export async function getSyncOperationById(operationId: string) {
    const operation = await prisma.syncOperation.findUnique({
        where: { operationId },
        include: {
            delivery: {
                include: { household: true },
            },
            performer: {
                select: {
                    id: true,
                    fullName: true,
                    email: true,
                },
            },
        },
    });

    if (!operation) {
        throw new AppError(404, "Synchronization record not found");
    }

    return operation;
}