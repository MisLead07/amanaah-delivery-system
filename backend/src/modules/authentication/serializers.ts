import { z } from "zod";

export const setupAdminSchema = z.object({
    fullName: z.string().trim().min(2).max(150),
    email: z.string().trim().email().max(255).transform(v => v.toLowerCase()),
    phone: z.string().trim().min(7).max(20),
    password: z.string().min(8).max(72),
});

export const loginSchema = z.object({
    email: z.string().trim().email().transform(v => v.toLowerCase()),
    password: z.string().min(1),
});

export const refreshSchema = z.object({
    refreshToken: z.string().min(1),
});

export type SetupAdminInput = z.infer<typeof setupAdminSchema>;
export type LoginInput = z.infer<typeof loginSchema>;
