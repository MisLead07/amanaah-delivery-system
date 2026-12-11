import { z } from "zod";

const dateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, "Date must be YYYY-MM-DD");

export const createDeliverySchema = z.object({
    courierCode: z.string().trim().min(1).max(100),
    householdId: z.string().uuid(),
    assignedTo: z.string().uuid(),
    scheduledDate: dateSchema,
});

export const assignDeliverySchema = z.object({
    assignedTo: z.string().uuid().optional(),
    scheduledDate: dateSchema.optional(),
}).refine(
    data => data.assignedTo !== undefined || data.scheduledDate !== undefined,
    "Provide assignedTo or scheduledDate"
);