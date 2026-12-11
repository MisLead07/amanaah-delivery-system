
import "dotenv/config";
import bcrypt from "bcrypt";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../generated/prisma/client.js";

if (process.env.NODE_ENV === "production") {
    throw new Error("Demo seed data must not be inserted into production.");
}

const databaseUrl = process.env.DATABASE_URL;

if (!databaseUrl) {
    throw new Error("DATABASE_URL is not configured.");
}

const adapter = new PrismaPg({ connectionString: databaseUrl });
const prisma = new PrismaClient({ adapter });

const DEMO_PASSWORD = "Amaanah@123";

const households = [
    ["Ahmed Family", "Bandra West", 19.0596, 72.8295],
    ["Ali Family", "Bandra East", 19.0550, 72.8460],
    ["Hussain Family", "Khar", 19.0728, 72.8370],
    ["Mohamed Family", "Santacruz", 19.0820, 72.8410],
    ["Patel Family", "Andheri West", 19.1364, 72.8296],
    ["Shaikh Family", "Andheri East", 19.1197, 72.8697],
    ["Merchant Family", "Jogeshwari", 19.1370, 72.8490],
    ["Memon Family", "Goregaon", 19.1663, 72.8526],
    ["Kapadia Family", "Malad", 19.1874, 72.8484],
    ["Bohra Family", "Kandivali", 19.2043, 72.8510],
    ["Qureshi Family", "Borivali", 19.2307, 72.8567],
    ["Siddiqui Family", "Dahisar", 19.2500, 72.8590],
    ["Rizvi Family", "Kurla", 19.0726, 72.8845],
    ["Chaudhary Family", "Ghatkopar", 19.0860, 72.9081],
    ["Ansari Family", "Vikhroli", 19.1111, 72.9278],
    ["Khan Family", "Powai", 19.1176, 72.9060],
    ["Malik Family", "Chembur", 19.0522, 72.8990],
    ["Yusuf Family", "Govandi", 19.0554, 72.9230],
    ["Abbas Family", "Mulund", 19.1726, 72.9560],
    ["Rangwala Family", "Thane", 19.2183, 72.9781],
] as const;

async function main() {
    const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);

    const admin = await prisma.user.upsert({
        where: { email: "admin@amaanah.demo" },
        update: {
            fullName: "ADS Demo Admin",
            passwordHash,
            isActive: true,
        },
        create: {
            fullName: "ADS Demo Admin",
            email: "admin@amaanah.demo",
            phone: "+919900000001",
            passwordHash,
            role: "ADMIN",
        },
    });

    const partners = await Promise.all(
        [1, 2].map((number) =>
            prisma.user.upsert({
                where: { email: `partner${number}@amaanah.demo` },
                update: {
                    fullName: `Demo Delivery Partner ${number}`,
                    passwordHash,
                    isActive: true,
                },
                create: {
                    fullName: `Demo Delivery Partner ${number}`,
                    email: `partner${number}@amaanah.demo`,
                    phone: `+91990000000${number + 1}`,
                    passwordHash,
                    role: "DELIVERY_PARTNER",
                },
            }),
        ),
    );

    const now = new Date();
    const scheduledDate = new Date(
        Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()),
    );

    for (const [index, householdData] of households.entries()) {
        const [name, area, latitude, longitude] = householdData;
        const number = index + 1;

        const qrToken = `ADS-DEMO-HOUSEHOLD-${String(number).padStart(3, "0")}`;

        const household = await prisma.household.upsert({
            where: { qrToken },
            update: {
                householdName: name,
                contactNumber: `+919800000${String(number).padStart(4, "0")}`,
                address: `${number}, Demo Residential Road, ${area}, Mumbai`,
                area,
                city: "Mumbai",
                postalCode: "400001",
                latitude,
                longitude,
            },
            create: {
                qrToken,
                householdName: name,
                contactNumber: `+919800000${String(number).padStart(4, "0")}`,
                address: `${number}, Demo Residential Road, ${area}, Mumbai`,
                area,
                city: "Mumbai",
                postalCode: "400001",
                latitude,
                longitude,
            },
        });

        const partner = partners[index % partners.length];

        await prisma.delivery.upsert({
            where: {
                courierCode: `ADS-DEMO-${String(number).padStart(3, "0")}`,
            },
            update: {
                householdId: household.id,
                assignedTo: partner.id,
                assignedBy: admin.id,
                scheduledDate,
                status: "PENDING",
                failureReason: null,
                completedAt: null,
            },
            create: {
                courierCode: `ADS-DEMO-${String(number).padStart(3, "0")}`,
                householdId: household.id,
                assignedTo: partner.id,
                assignedBy: admin.id,
                scheduledDate,
                status: "PENDING",
                assignedAt: new Date(),
            },
        });
    }

    console.log("Demo data seeded successfully.");
    console.log("Admin: admin@amaanah.demo");
    console.log("Partner 1: partner1@amaanah.demo");
    console.log("Partner 2: partner2@amaanah.demo");
    console.log(`Password for all accounts: ${DEMO_PASSWORD}`);
    console.log("Households: 20");
    console.log("Deliveries: 20");
    console.log("QR tokens: ADS-DEMO-HOUSEHOLD-001 to ADS-DEMO-HOUSEHOLD-020");
}

main()
    .catch((error) => {
        console.error("Seed failed:", error);
        process.exitCode = 1;
    })
    .finally(async () => {
        await prisma.$disconnect();
    });
