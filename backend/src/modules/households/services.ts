import { randomUUID } from "node:crypto";
import { prisma } from "../../config/database.js";
import { AppError } from "../../core/exceptions/app-error.js";

export async function createHousehold(data: {
    householdName: string;
    contactNumber: string;
    address: string;
    area?: string;
    city?: string;
    postalCode?: string;
    latitude?: number | null;
    longitude?: number | null;
}) {
    return prisma.household.create({
        data: {
            ...data,
            qrToken: randomUUID(),
        },
    });
}

export async function getHouseholds(search?: string) {
    return prisma.household.findMany({
        where: search
            ? {
                OR: [
                    { householdName: { contains: search, mode: "insensitive" } },
                    { contactNumber: { contains: search } },
                    { address: { contains: search, mode: "insensitive" } },
                ],
            }
            : undefined,
        orderBy: { householdName: "asc" },
    });
}

export async function getHouseholdById(id: string) {
    const household = await prisma.household.findUnique({
        where: { id },
    });

    if (!household) {
        throw new AppError(404, "Household not found");
    }

    return household;
}

export async function updateHousehold(
    id: string,
    data: {
        householdName?: string;
        contactNumber?: string;
        address?: string;
        area?: string;
        city?: string;
        postalCode?: string;
        latitude?: number | null;
        longitude?: number | null;
    }
) {
    const result = await prisma.household.updateMany({
        where: { id },
        data,
    });

    if (result.count === 0) {
        throw new AppError(404, "Household not found");
    }

    return getHouseholdById(id);
}