import { prisma } from "../../config/database.js";
import { AppError } from "../../core/exceptions/app-error.js";

function parseDate(date: string) {
    return new Date(`${date}T00:00:00.000Z`);
}

function getTodayIndiaDate() {
    return new Intl.DateTimeFormat("en-CA", {
        timeZone: "Asia/Kolkata",
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
    }).format(new Date());
}

async function validateAssignment(userId: string) {
    const user = await prisma.user.findFirst({
        where: {
            id: userId,
            role: "DELIVERY_PARTNER",
            isActive: true,
        },
        select: { id: true },
    });

    if (!user) {
        throw new AppError(400, "Active delivery partner not found");
    }
}

export async function createDelivery(
    data: {
        courierCode: string;
        householdId: string;
        assignedTo: string;
        scheduledDate: string;
    },
    assignedBy: string
) {
    await validateAssignment(data.assignedTo);

    try {
        return await prisma.delivery.create({
            data: {
                courierCode: data.courierCode,
                householdId: data.householdId,
                assignedTo: data.assignedTo,
                assignedBy,
                scheduledDate: parseDate(data.scheduledDate),
                assignedAt: new Date(),

            },
            include: {
                household: true,
                deliveryPartner: {
                    select: { id: true, fullName: true, phone: true },
                },
            },
        });
    } catch (error) {
        if (
            typeof error === "object" &&
            error !== null &&
            "code" in error &&
            error.code === "P2002"
        ) {
            throw new AppError(409, "Courier code already exists");
        }
        if (
            typeof error === "object" &&
            error !== null &&
            "code" in error &&
            error.code === "P2003"
        ) {
            throw new AppError(404, "Household or assigned user not found");
        }
        throw error;
    }
}

export async function getDeliveries(
    user: { id: string; role: string },
    date?: string
) {
    return prisma.delivery.findMany({
        where: {
            ...(date ? { scheduledDate: parseDate(date) } : {}),
            ...(user.role === "DELIVERY_PARTNER"
                ? { assignedTo: user.id }
                : {}),
        },
        include: {
            household: true,
            deliveryPartner: {
                select: {
                    id: true,
                    fullName: true,
                    phone: true,
                },
            },
        },
        orderBy: [
            { scheduledDate: "desc" },
            { createdAt: "desc" },
        ],
    });
}

export async function getDeliveryById(
    deliveryId: string,
    user: { id: string; role: string }
) {
    const delivery = await prisma.delivery.findUnique({
        where: { id: deliveryId },
        include: {
            household: true,
            deliveryPartner: {
                select: { id: true, fullName: true, phone: true },
            },
        },
    });

    if (!delivery) {
        throw new AppError(404, "Delivery not found");
    }

    if (user.role !== "ADMIN" && delivery.assignedTo !== user.id) {
        throw new AppError(403, "You cannot access this delivery");
    }

    return delivery;
}

export async function assignDelivery(
    deliveryId: string,
    data: { assignedTo?: string; scheduledDate?: string }
) {
    const delivery = await prisma.delivery.findUnique({
        where: { id: deliveryId },
        select: { id: true, status: true },
    });

    if (!delivery) {
        throw new AppError(404, "Delivery not found");
    }

    if (delivery.status !== "PENDING") {
        throw new AppError(409, "Only pending deliveries can be reassigned");
    }

    if (data.assignedTo) {
        await validateAssignment(data.assignedTo);
    }

    return prisma.delivery.update({
        where: { id: deliveryId },
        data: {
            ...(data.assignedTo ? { assignedTo: data.assignedTo } : {}),
            ...(data.scheduledDate ? { scheduledDate: parseDate(data.scheduledDate) } : {}),
        },
        include: {
            household: true,
            deliveryPartner: {
                select: { id: true, fullName: true, phone: true },
            },
        },
    });
}

export async function getDeliveryProof(deliveryId: string) {
    const proof = await prisma.deliveryProof.findUnique({
        where: { deliveryId },
        include: {
            delivery: {
                select: {
                    id: true,
                    courierCode: true,
                    status: true,
                    household: {
                        select: {
                            householdName: true,
                            address: true,
                        },
                    },
                },
            },
            recorder: {
                select: {
                    id: true,
                    fullName: true,
                    phone: true,
                },
            },
        },
    });

    if (!proof) {
        throw new AppError(404, "Delivery proof not found");
    }

    return proof;
}