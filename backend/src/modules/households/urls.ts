import { Router } from "express";
import { authenticate, authorize } from "../../core/middleware/auth.middleware.js";
import {
    createHouseholdView,
    getHouseholdsView,
    getHouseholdView,
    updateHouseholdView,
} from "./views.js";

const router = Router();

router.use(authenticate);

router.get("/", getHouseholdsView);
router.get("/:id", getHouseholdView);

router.post("/", authorize("ADMIN"), createHouseholdView);
router.patch("/:id", authorize("ADMIN"), updateHouseholdView);

export default router;