import type { RequestHandler } from "express";
import { z } from "zod";
import {
    createHousehold,
    getHouseholds,
    getHouseholdById,
    updateHousehold,
} from "./services.js";
import {
    createHouseholdSchema,
    updateHouseholdSchema,
} from "./serializers.js";

export const createHouseholdView: RequestHandler = async (req, res) => {
    const data = createHouseholdSchema.parse(req.body);
    const household = await createHousehold(data);

    res.status(201).json({
        success: true,
        message: "Household created successfully",
        data: household,
    });
};

export const getHouseholdsView: RequestHandler = async (req, res) => {
    const search = z.string().trim().max(150).optional().parse(req.query.search);

    const households = await getHouseholds(search);

    res.status(200).json({
        success: true,
        data: households,
    });
};

export const getHouseholdView: RequestHandler = async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const household = await getHouseholdById(id);

    res.status(200).json({
        success: true,
        data: household,
    });
};

export const updateHouseholdView: RequestHandler = async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const data = updateHouseholdSchema.parse(req.body);

    const household = await updateHousehold(id, data);

    res.status(200).json({
        success: true,
        message: "Household updated successfully",
        data: household,
    });
};