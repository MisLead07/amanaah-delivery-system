
declare global {
    namespace Express {
        interface Request {
            user?: {
                id: string;
                role: "ADMIN" | "DELIVERY_PARTNER";
            };
        }
    }
}

export { };