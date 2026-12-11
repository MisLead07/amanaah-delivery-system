import { prisma } from "../../config/database.js";
import { AppError } from "../../core/exceptions/app-error.js";

function getTodayIndiaDate() {
    return new Intl.DateTimeFormat("en-CA", {
        timeZone: "Asia/Kolkata",
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
    }).format(new Date());
}

export async function getDailySummary(
    requester: { id: string; role: string },
    date?: string,
    requestedUserId?: string
) {
    if (requester.role !== "ADMIN" && requestedUserId) {
        throw new AppError(403, "You cannot view another partner's summary");
    }

    const targetUserId = requestedUserId ?? (
        requester.role === "DELIVERY_PARTNER" ? requester.id : undefined
    );

    if (targetUserId) {
        const user = await prisma.user.findFirst({
            where: { id: targetUserId, role: "DELIVERY_PARTNER" },
            select: { id: true, fullName: true },
        });

        if (!user) {
            throw new AppError(404, "Delivery partner not found");
        }
    }

    const selectedDate = date ?? getTodayIndiaDate();
    const start = new Date(`${selectedDate}T00:00:00.000Z`);
    const end = new Date(start);
    end.setUTCDate(end.getUTCDate() + 1);

    const deliveries = await prisma.delivery.findMany({
        where: {
            scheduledDate: { gte: start, lt: end },
            ...(targetUserId ? { assignedTo: targetUserId } : {}),
        },
        select: {
            id: true,
            status: true,
            failureReason: true,
        },
    });

    const total = deliveries.length;
    const delivered = deliveries.filter(d => d.status === "DELIVERED").length;
    const failed = deliveries.filter(d => d.status === "FAILED").length;
    const pending = deliveries.filter(d => d.status === "PENDING").length;

    return {
        date: selectedDate,
        ...(targetUserId ? { deliveryPartner: targetUserId } : {}),
        total,
        delivered,
        failed,
        pending,
        completionRate: total > 0
            ? Number(((delivered / total) * 100).toFixed(2))
            : 0,
        failureBreakdown: {
            notAtHome: deliveries.filter(d => d.failureReason === "NOT_AT_HOME").length,
            wrongAddress: deliveries.filter(d => d.failureReason === "WRONG_ADDRESS").length,
            refused: deliveries.filter(d => d.failureReason === "REFUSED").length,
        },
    };
}

export async function getOverallSummary(
    requester: { id: string; role: string }
) {
    const deliveries = await prisma.delivery.findMany({
        where: requester.role === "DELIVERY_PARTNER"
            ? { assignedTo: requester.id }
            : undefined,
        select: {
            status: true,
            failureReason: true,
        },
    });

    const total = deliveries.length;
    const delivered = deliveries.filter(d => d.status === "DELIVERED").length;
    const failed = deliveries.filter(d => d.status === "FAILED").length;
    const pending = deliveries.filter(d => d.status === "PENDING").length;

    return {
        totalDeliveries: total,
        delivered,
        failed,
        pending,
        completionRate: total > 0
            ? Number(((delivered / total) * 100).toFixed(2))
            : 0,
        failureBreakdown: {
            notAtHome: deliveries.filter(d => d.failureReason === "NOT_AT_HOME").length,
            wrongAddress: deliveries.filter(d => d.failureReason === "WRONG_ADDRESS").length,
            refused: deliveries.filter(d => d.failureReason === "REFUSED").length,
        },
    };
}