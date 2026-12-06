# Track_me Backend

A production-ready, clean, scalable modular monolithic backend built with Node.js, Express, TypeScript, Prisma, and PostgreSQL (Supabase) for the **Track_me - Employee Tracking & Management App**.

## Table of Contents

- [Features](#features)
- [Tech Stack](#tech-stack)
- [Directory Structure](#directory-structure)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Database Migrations & Seeding](#database-migrations--seeding)
- [API Documentation](#api-documentation)
- [Docker Setup](#docker-setup)
- [Deployment on Render](#deployment-on-render)

---

## Features

1. **Authentication (Twilio OTP Login)**: Dual support for Twilio SMS delivery and a sandbox mock mode for local development. Handles JWT access tokens, refresh tokens, and device sessions.
2. **User Management**: Complete RBAC (Admin, Manager, Employee) crud operations, department categorization, and manager assignments.
3. **Attendance Management**: One-click check-in/out with selfie upload links, GPS coordinate validation, and automatic working minutes calculation.
4. **Real-time Location Tracking**: Background geolocation updates, location history, and current active status list, optimized with indexes.
5. **Task Management**: Create tasks, assign priorities (Low to Critical), track workflows (Pending to Approved/Rejected), add comments, and link file attachments.
6. **Daily Reports**: File reports with links to attachments, view history, and coordinate manager reviews.
7. **Notifications**: In-app notifications with read/unread status updates.
8. **Audit Logging**: Comprehensive login logs, API calls, user management audits, and database-level tracking.

---

## Tech Stack

- **Framework**: Express.js with TypeScript
- **Database ORM**: Prisma ORM (relational queries with PostgreSQL)
- **Validation**: Zod Schemas
- **Security**: Helmet, CORS, JWT
- **Documentation**: Swagger UI & OpenAPI Specification

---

## Directory Structure

```
src/
├── config/        # Environment configurations & third party client setups
├── middleware/    # Auth verification, role checks, global error and schema validations
├── modules/       # Modular features: auth, users, attendance, locations, tasks, reports, notifications, audit
├── routes/        # Main Router
├── swagger/       # Swagger/OpenAPI setup configurations
├── utils/         # Helper functions (Errors, response formats, JWT utilities)
└── server.ts      # Server initialization
```

---

## Prerequisites

- **Node.js**: v20 or higher
- **NPM**: v9 or higher
- **PostgreSQL**: Local database or Supabase URL

---

## Getting Started

1. **Clone & Install Dependencies**:
   ```bash
   npm install
   ```

2. **Configure Environment Variables**:
   Copy `.env.example` to `.env` and fill out your variables:
   ```bash
   cp .env.example .env
   ```

3. **Run Development Server**:
   ```bash
   npm run dev
   ```

4. **Build Production Server**:
   ```bash
   npm run build
   npm start
   ```

---

## Database Migrations & Seeding

1. **Run Database Migrations**:
   This runs the Prisma schema migration against your configured PostgreSQL database.
   ```bash
   npx prisma migrate dev --name init
   ```

2. **Seed Initial Database Roles & Users**:
   Seeds roles (`ADMIN`, `MANAGER`, `EMPLOYEE`) and dummy credentials.
   ```bash
   npm run prisma:seed
   ```
   **Default Seed Users**:
   - Admin: `+1111111111`
   - Manager: `+2222222222`
   - Employee: `+3333333333`

---

## API Documentation

Interactive Swagger documentation is available once the server starts:
- URL: `http://localhost:3000/api-docs`

---

## Docker Setup

Build and run using the production Dockerfile:

```bash
# Build the Docker image
docker build -t track_me-backend .

# Run the Docker container
docker run -p 3000:3000 --env-file .env track_me-backend
```

---

## Deployment on Render

To deploy this backend on [Render](https://render.com/):

1. **Fork/Push Code to GitHub**:
   Upload this repository to your GitHub profile.

2. **Create a New Web Service**:
   - Go to your Render Dashboard and click **New > Web Service**.
   - Connect your GitHub repository.

3. **Configure Build & Start Settings**:
   - **Environment**: `Node`
   - **Build Command**: `npm install && npm run build`
   - **Start Command**: `node dist/src/server.js`

4. **Add Environment Variables**:
   Click on the **Environment** tab and add all parameters defined in `.env.example`:
   - `DATABASE_URL`: Your Supabase connection string.
   - `JWT_ACCESS_SECRET`: Generate a random hash.
   - `JWT_REFRESH_SECRET`: Generate a random hash.
   - `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_PHONE_NUMBER` (if using SMS verification, otherwise keep `TWILIO_MOCK=true`).
   - `NODE_ENV`: `production`

5. **Deploy**:
   Render will build the application and start listening on port 3000 (Render automatically configures port routing). Make sure to trigger Prisma migrations during your build or release phase if required:
   ```bash
   npm install && npx prisma migrate deploy && npm run build
   ```
