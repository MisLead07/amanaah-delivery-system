
import bcrypt from "bcrypt";
import jwt, { type JwtPayload, type SignOptions } from "jsonwebtoken";
import { createHash, randomUUID } from "node:crypto";

import { prisma } from "../../config/database.js";
import { env } from "../../config/env.js";
import { AppError } from "../../core/exceptions/app-error.js";

type AuthUser = {
    id: string;
    fullName: string;
    email: string;
    phone: string;
    role: string;
};

function sanitizeUser(user: AuthUser) {
    return {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        phone: user.phone,
        role: user.role,
    };
}

function hashToken(token: string): string {
    return createHash("sha256").update(token).digest("hex");
}

function generateAccessToken(user: AuthUser): string {
    return jwt.sign(
        { role: user.role },
        env.jwtAccessSecret,
        {
            subject: user.id,
            expiresIn: env.accessTokenExpiry as SignOptions["expiresIn"],
        },
    );
}

function generateRefreshToken(user: AuthUser) {
    const token = jwt.sign(
        {},
        env.jwtRefreshSecret,
        {
            subject: user.id,
            jwtid: randomUUID(),
            expiresIn: env.refreshTokenExpiry as SignOptions["expiresIn"],
        },
    );

    const payload = jwt.decode(token) as JwtPayload;

    return {
        token,
        tokenHash: hashToken(token),
        expiresAt: new Date(payload.exp! * 1000),
    };
}

async function saveRefreshToken(
    userId: string,
    tokenHash: string,
    expiresAt: Date,
) {
    await prisma.refreshToken.create({
        data: {
            userId,
            tokenHash,
            expiresAt,
        },
    });
}

async function createTokenResponse(user: AuthUser) {
    const accessToken = generateAccessToken(user);
    const refresh = generateRefreshToken(user);

    await saveRefreshToken(user.id, refresh.tokenHash, refresh.expiresAt);

    return {
        accessToken,
        refreshToken: refresh.token,
        user: sanitizeUser(user),
    };
}

export async function setupAdmin(data: {
    fullName: string;
    email: string;
    phone: string;
    password: string;
}) {
    const existingAdmin = await prisma.user.findFirst({
        where: { role: "ADMIN" },
    });

    if (existingAdmin) {
        throw new AppError(409, "Admin account already exists");
    }

    const passwordHash = await bcrypt.hash(data.password, 12);

    try {
        return await prisma.user.create({
            data: {
                fullName: data.fullName,
                email: data.email.toLowerCase(),
                phone: data.phone,
                passwordHash,
                role: "ADMIN",
            },
            select: {
                id: true,
                fullName: true,
                email: true,
                phone: true,
                role: true,
            },
        });
    } catch (error) {
        if (
            error instanceof Error &&
            error.message.includes("Unique constraint")
        ) {
            throw new AppError(409, "An account with these details already exists");
        }
        throw error;
    }
}

export async function login(email: string, password: string) {
    const user = await prisma.user.findUnique({
        where: { email: email.toLowerCase() },
    });

    if (!user || !(await bcrypt.compare(password, user.passwordHash))) {
        throw new AppError(401, "Invalid email or password");
    }

    if (!user.isActive) {
        throw new AppError(403, "Your account is inactive");
    }

    return createTokenResponse(user);
}

export async function refreshTokens(refreshToken: string) {
    let payload: JwtPayload;

    try {
        const decoded = jwt.verify(
            refreshToken,
            env.jwtRefreshSecret,
        );

        if (typeof decoded === "string" || !decoded.sub) {
            throw new Error("Invalid token payload");
        }

        payload = decoded;
    } catch {
        throw new AppError(401, "Invalid or expired refresh token");
    }

    const tokenHash = hashToken(refreshToken);

    return prisma.$transaction(async (tx) => {
        const existingToken = await tx.refreshToken.findUnique({
            where: { tokenHash },
        });

        if (
            !existingToken ||
            existingToken.revokedAt ||
            existingToken.expiresAt <= new Date() ||
            existingToken.userId !== payload.sub
        ) {
            throw new AppError(401, "Refresh token is invalid or revoked");
        }

        const user = await tx.user.findUnique({
            where: { id: payload.sub },
        });

        if (!user || !user.isActive) {
            throw new AppError(401, "Account is unavailable");
        }

        const revoked = await tx.refreshToken.updateMany({
            where: {
                id: existingToken.id,
                revokedAt: null,
            },
            data: {
                revokedAt: new Date(),
            },
        });

        if (revoked.count !== 1) {
            throw new AppError(401, "Refresh token has already been used");
        }

        const accessToken = generateAccessToken(user);
        const refresh = generateRefreshToken(user);

        await tx.refreshToken.create({
            data: {
                userId: user.id,
                tokenHash: refresh.tokenHash,
                expiresAt: refresh.expiresAt,
            },
        });

        return {
            accessToken,
            refreshToken: refresh.token,
            user: sanitizeUser(user),
        };
    });
}

export async function logout(refreshToken: string) {
    await prisma.refreshToken.updateMany({
        where: {
            tokenHash: hashToken(refreshToken),
            revokedAt: null,
        },
        data: {
            revokedAt: new Date(),
        },
    });

    return { message: "Logged out successfully" };
}


export async function getCurrentUser(userId: string) {
    const user = await prisma.user.findUnique({
        where: { id: userId },
        select: {
            id: true,
            fullName: true,
            email: true,
            phone: true,
            role: true,
            isActive: true,
        },
    });

    if (!user || !user.isActive) {
        throw new AppError(401, "User account is unavailable");
    }

    return user;
}
