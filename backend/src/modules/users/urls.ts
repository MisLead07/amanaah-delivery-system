import { Router } from "express";
import { authenticate, authorize } from "../../core/middleware/auth.middleware.js";
import {
    createUserView,
    getUsersView,
    updateUserStatusView,
} from "./views.js";

const router = Router();

router.use(authenticate, authorize("ADMIN"));

router.post("/", createUserView);
router.get("/", getUsersView);
router.patch("/:id/status", updateUserStatusView);

export default router;