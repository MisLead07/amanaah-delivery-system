import { z } from "zod";

const baseSchema = z.object({
    operationId: z.string().uuid(),
    deliveryId: z.string().uuid(),
    latitude: z.number().min(-90).max(90),
    longitude: z.number().min(-180).max(180),
    recordedAt: z.string().datetime({ offset: true }),
});

export const syncOperationSchema = z.discriminatedUnion("operationType", [
    baseSchema.extend({
        operationType: z.literal("MARK_DELIVERED"),
        qrToken: z.string().min(1),
        scannedItsId: z.string().trim().min(1).max(50),
        signaturePath: z.string().trim().min(1).max(500),
    }),
    baseSchema.extend({
        operationType: z.literal("MARK_FAILED"),
        failureReason: z.enum([
            "NOT_AT_HOME",
            "WRONG_ADDRESS",
            "REFUSED",
        ]),
    }),
]);

export type SyncOperationInput = z.infer<typeof syncOperationSchema>;