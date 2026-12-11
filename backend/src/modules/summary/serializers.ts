import { z } from "zod";

export const summaryQuerySchema = z.object({
    date: z.string()
        .regex(/^\d{4}-\d{2}-\d{2}$/)
        .optional(),
    userId: z.string().uuid().optional(),
});