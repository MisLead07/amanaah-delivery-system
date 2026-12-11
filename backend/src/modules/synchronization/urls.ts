import { Router } from "express";
import {
    authenticate,
    authorize,
} from "../../core/middleware/auth.middleware.js";

import { syncDeliveryView } from "./views.js";
import {
    getSyncOperationsView,
    getSyncOperationView,
} from "./views.js";
import { uploadSignature, } from "./upload.js";
import { uploadSignatureView } from "./upload.views.js";

const router = Router();

router.use(authenticate);

router.post(
    "/operations",
    authorize("DELIVERY_PARTNER"),
    syncDeliveryView
);

router.get(
    "/operations",
    authorize("ADMIN"),
    getSyncOperationsView
);

router.get(
    "/operations/:operationId",
    authorize("ADMIN"),
    getSyncOperationView
);

router.post(
    "/signatures",
    authorize("DELIVERY_PARTNER"),
    uploadSignature.single("signature"),
    uploadSignatureView
);

export default router;