import { z } from "zod";

export const createUserSchema = z.object({
    fullName: z.string().trim().min(2).max(150),
    email: z.string().trim().email().max(255).transform(v => v.toLowerCase()),
    phone: z.string().trim().min(7).max(20),
    password: z.string().min(8).max(72),
});

export const updateUserStatusSchema = z.object({
    isActive: z.boolean(),
});