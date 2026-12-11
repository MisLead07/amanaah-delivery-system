import type { RequestHandler } from "express";
import { summaryQuerySchema } from "./serializers.js";
import { getDailySummary, getOverallSummary } from "./services.js";

export const dailySummaryView: RequestHandler = async (req, res) => {
    const query = summaryQuerySchema.parse(req.query);

    const summary = await getDailySummary(
        req.user!,
        query.date,
        query.userId
    );

    res.status(200).json({
        success: true,
        data: summary,
    });
};

export const overallSummaryView: RequestHandler = async (req, res) => {
    const summary = await getOverallSummary(req.user!);

    res.status(200).json({
        success: true,
        data: summary,
    });
};