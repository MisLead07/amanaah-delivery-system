import { z } from "zod";

export const createHouseholdSchema = z.object({
    householdName: z.string().trim().min(2).max(150),
    contactNumber: z.string().trim().min(7).max(20),
    address: z.string().trim().min(5),
    area: z.string().trim().optional(),
    city: z.string().trim().optional(),
    postalCode: z.string().trim().optional(),
    latitude: z.number().min(-90).max(90).nullable().optional(),
    longitude: z.number().min(-180).max(180).nullable().optional(),
});

export const updateHouseholdSchema = createHouseholdSchema.partial();