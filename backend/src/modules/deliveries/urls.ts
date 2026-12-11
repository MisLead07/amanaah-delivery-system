import { Router } from "express";
import { authenticate, authorize } from "../../core/middleware/auth.middleware.js";
import {
    createDeliveryView,
    getDeliveriesView,
    getDeliveryView,
    assignDeliveryView,
    getDeliveryProofView,
    getDeliverySignatureView
} from "./views.js";

const router = Router();

router.use(authenticate);

router.get("/", getDeliveriesView);
router.get("/:id", getDeliveryView);
router.get(
    "/:id/proof",
    authorize("ADMIN"),
    getDeliveryProofView
);
router.get(
    "/:id/proof/signature",
    authorize("ADMIN"),
    getDeliverySignatureView
);

router.post("/", authorize("ADMIN"), createDeliveryView);
router.patch("/:id/assign", authorize("ADMIN"), assignDeliveryView);
export default router;