import { Router } from "express";
import { authenticate } from "../../core/middleware/auth.middleware.js";
import { dailySummaryView, overallSummaryView } from "./views.js";

const router = Router();

router.use(authenticate);

router.get("/daily", dailySummaryView);
router.get("/overview", overallSummaryView);

export default router;