import bcrypt from "bcrypt";
import { prisma } from "../../config/database.js";
import { AppError } from "../../core/exceptions/app-error.js";

export async function createDeliveryPartner(data: {
    fullName: string;
    email: string;
    phone: string;
    password: string;
}) {
    const passwordHash = await bcrypt.hash(data.password, 12);

    try {
        return await prisma.user.create({
            data: {
                fullName: data.fullName,
                email: data.email,
                phone: data.phone,
                passwordHash,
                role: "DELIVERY_PARTNER",
            },
            select: {
                id: true,
                fullName: true,
                email: true,
                phone: true,
                role: true,
                isActive: true,
                createdAt: true,
            },
        });
    } catch (error) {
        if (error instanceof Error && error.message.includes("Unique constraint")) {
            throw new AppError(409, "Email or phone number already exists");
        }
        throw error;
    }
}

export async function getDeliveryPartners() {
    return prisma.user.findMany({
        where: { role: "DELIVERY_PARTNER" },
        select: {
            id: true,
            fullName: true,
            email: true,
            phone: true,
            role: true,
            isActive: true,
            createdAt: true,
        },
        orderBy: { createdAt: "desc" },
    });
}

export async function updateDeliveryPartnerStatus(
    userId: string,
    isActive: boolean
) {
    const result = await prisma.user.updateMany({
        where: {
            id: userId,
            role: "DELIVERY_PARTNER",
        },
        data: { isActive },
    });

    if (result.count === 0) {
        throw new AppError(404, "Delivery partner not found");
    }

    return { message: `Delivery partner ${isActive ? "activated" : "deactivated"} successfully` };
}