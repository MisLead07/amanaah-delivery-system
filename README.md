# Amaanah Delivery System (ADS)

A delivery management system for tracking and managing household deliveries, including delivery assignments, QR-based household verification, digital proof of delivery, and offline synchronization.

## Overview

Amaanah Delivery System (ADS) consists of three applications:

- **Mobile Application:** Flutter Android application for delivery partners.
- **Admin Panel:** Flutter Web application for administrators.
- **Backend API:** Node.js, Express, TypeScript, and PostgreSQL.

The system is designed to support reliable delivery operations, including situations where internet connectivity is unavailable.

## Technology Stack

| Component | Technologies |
|---|---|
| Mobile | Flutter, Dart, BLoC/Cubit |
| Admin Panel | Flutter Web, Dart |
| Backend | Node.js, Express.js, TypeScript |
| Database | PostgreSQL |
| ORM | Prisma |
| Authentication | JWT, Refresh Tokens |
| Local Storage | Drift (SQLite) |
| Networking | Dio |
| Offline Support | Connectivity monitoring, queued synchronization |
| Containerization | Docker |

## Features

### Delivery Partner Mobile Application

- Secure login and session management.
- View assigned deliveries.
- Search and filter deliveries by status.
- View household details and contact information.
- View delivery locations and distance-based sorting.
- Scan household QR codes before completing deliveries.
- Capture recipient ITS ID.
- Capture digital signature as proof of delivery.
- Record GPS coordinates and completion timestamps.
- Mark deliveries as delivered or failed.
- Record failure reasons.
- Cache deliveries locally.
- Queue delivery updates when offline.
- Automatically synchronize pending operations when connectivity returns.
- Idempotent synchronization to prevent duplicate operations.

### Admin Web Panel

- Admin authentication.
- Dashboard with delivery summaries.
- Manage delivery partners and staff.
- Manage households and their details.
- Generate and display household QR codes.
- Create and assign deliveries.
- View and manage delivery statuses.
- Reassign deliveries to delivery partners.

### Backend API

- JWT-based authentication and refresh-token management.
- Role-based access control.
- Household management.
- Delivery creation, assignment, and status management.
- QR-token verification.
- Delivery proof and signature upload.
- GPS and timestamp recording.
- Offline synchronization endpoint.
- Idempotent operation processing.
- Delivery summary endpoints.

## Architecture

The project follows a feature-first structure with separation of responsibilities.

### Repository Structure

```text
amaanah-delivery-system/
├── backend/
│   ├── prisma/
│   │   ├── schema.prisma
│   │   └── seed.ts
│   ├── src/
│   │   ├── config/
│   │   ├── core/
│   │   └── modules/
│   └── package.json
│
├── frontend/
│   ├── mobile/
│   │   └── lib/
│   │       ├── core/
│   │       └── features/
│   │
│   └── admin/
│       └── lib/
│           ├── core/
│           └── features/
│
├── api-tests/
│   └── ADS/
│
└── README.md
```

### Mobile and Admin

The Flutter applications use feature-first organization, with Cubit for state management and separate presentation, repository, and service responsibilities.

### Backend

The backend is organized into modules for authentication, users, households, deliveries, synchronization, and related functionality.

Prisma manages database access and schema definitions.

## Getting Started

### Prerequisites

Install the following:

- Node.js and npm
- Flutter SDK
- Docker Desktop
- PostgreSQL (or use the provided Docker configuration)
- Android Studio or an Android device
- Google Chrome for the admin web application

### 1. Clone the Repository

```bash
git clone https://github.com/MisLead07/amanaah-delivery-system.git
cd amaanah-delivery-system
```

### 2. Start PostgreSQL

From the backend directory, configure the database environment variables in your `.env` file.

Example:

```env
DATABASE_URL="postgresql://USER:PASSWORD@localhost:5432/ads_db"
```

Start the PostgreSQL container using the project's Docker configuration.

```bash
docker compose up -d
```

Use the actual database credentials configured in your environment.

### 3. Configure and Start the Backend

```bash
cd backend
npm install
```

Generate the Prisma client:

```bash
npm run prisma:generate
```

Apply the database migrations:

```bash
npm run prisma:migrate
```

Seed the database with demo data:

```bash
npm run prisma:seed
```

Start the development server:

```bash
npm run dev
```

### 4. Run the Mobile Application

Configure the API base URL in the mobile application to point to the backend server.

For a physical Android device connected to the same local network as the development machine, use the development machine's LAN IP address rather than `localhost`.

Then run:

```bash
cd frontend/mobile
flutter pub get
flutter run
```

### 5. Run the Admin Panel

```bash
cd frontend/admin
flutter pub get
flutter run -d chrome
```

## Demo Credentials

The seed script creates the following demo accounts.

| Role | Email | Password |
|---|---|---|
| Administrator | admin@amaanah.demo | Amaanah@123 |
| Delivery Partner | partner1@amaanah.demo | Amaanah@123 |
| Delivery Partner | partner2@amaanah.demo | Amaanah@123 |

**Demo database data:**
- 3 demo users.
- 20 households.
- 20 deliveries.
- Household QR tokens from `ADS-DEMO-HOUSEHOLD-001` to `ADS-DEMO-HOUSEHOLD-020`.

Run `npm run prisma:seed` from the backend directory to populate the database.

These credentials are for local demonstration only.

## Offline Synchronization

The mobile application uses Drift (SQLite) to maintain locally cached deliveries and pending operations.

When a delivery partner completes an operation:

1. The application validates the required delivery information.
2. The operation is processed through the API when online.
3. When offline, the operation is stored locally with a unique operation ID.
4. Pending operations are synchronized when connectivity returns.
5. The backend uses operation IDs to prevent duplicate processing.

Initial authentication requires connectivity. Previously cached data and queued operations support offline usage after login.

## API Testing

The repository includes an API testing collection under:

```text
api-tests/ADS/
```

Use Bruno to import the collection, configure the local API base URL and authentication variables, and execute the available requests.

## Build

### Android Release APK

```bash
cd frontend/mobile
flutter build apk --release
```

Output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### Flutter Web Admin

```bash
cd frontend/admin
flutter build web
```

Output:

```text
build/web/
```

## Demo Video

A working demonstration video accompanies this submission.

The demonstration covers the administrator panel, household management, delivery assignment, delivery partner workflow, QR verification, and delivery completion.

## Known Limitations

- The current setup is intended for local development and demonstration; production deployment has not been configured.
- The mobile application's initial login requires an internet connection.
- Offline synchronization depends on the application running and connectivity being restored.
- iOS deployment and device testing require a macOS environment with Xcode and have not been verified as part of this submission.

## Author

**Mohammad Chulawala**

Computer Engineering Graduate  
Mumbai, India

GitHub: https://github.com/MisLead07

