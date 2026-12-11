
import { Router } from "express";

import {
    setupAdminView,
    loginView,
    refreshView,
    logoutView,
    currentUserView,
} from "./views.js";

import { authenticate } from "../../core/middleware/auth.middleware.js";

const router = Router();

router.post("/setup-admin", setupAdminView);
router.post("/login", loginView);
router.post("/refresh", refreshView);
router.post("/logout", logoutView);
router.get("/me", authenticate, currentUserView);

export default router;
