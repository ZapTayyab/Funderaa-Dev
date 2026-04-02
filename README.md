# Funderaa

> **Blockchain-Powered Startup Fundraising Platform**  
> Connect founders with investors. Every investment recorded immutably on Ethereum.

[![Flutter](https://img.shields.io/badge/Flutter-3.19-blue?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Backend-orange?logo=firebase)](https://firebase.google.com)
[![Ethereum](https://img.shields.io/badge/Blockchain-Sepolia-purple?logo=ethereum)](https://sepolia.etherscan.io)
[![TypeScript](https://img.shields.io/badge/Functions-TypeScript-blue?logo=typescript)](https://www.typescriptlang.org)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

---
## Smart Contract

| | |
|---|---|
| **Contract** | InvestmentLedger |
| **Network** | Ethereum Sepolia Testnet |
| **Address** | `0x56e2FC965181060EfB9Cd48235A8a13238F3fab4` |
| **Verified** | ✅ [View on Etherscan](https://sepolia.etherscan.io/address/0x56e2FC965181060EfB9Cd48235A8a13238F3fab4#code) |
| **Compiler** | Solidity v0.8.31 |
| **Optimization** | Disabled |

Every investment on Funderaa is recorded immutably on the Ethereum blockchain.
Verify any transaction independently at any time.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Screenshots](#screenshots)
- [Getting Started](#getting-started)
- [Firebase Setup](#firebase-setup)
- [Blockchain Setup](#blockchain-setup)
- [Running the App](#running-the-app)
- [Demo Accounts](#demo-accounts)
- [Deployment](#deployment)
- [API Reference](#api-reference)
- [Security](#security)
- [Contributing](#contributing)

---

## Overview

**VentureLink** is a full-stack mobile and web application that bridges the gap between startup founders and investors. Built as a student final year project, it demonstrates a production-grade architecture using Flutter, Firebase, and Ethereum blockchain integration.

### What makes it unique?
- Every confirmed investment is recorded **immutably on the Ethereum blockchain**
- Investors receive a **cryptographic receipt** with a transaction hash
- No single party can alter investment records — they exist permanently on-chain
- Full role-based access for Founders, Investors, and Admins

---

## Features

### Authentication
- Email/password register and login
- Forgot password via email reset link
- Role selection during registration (Founder / Investor)
- Auto user document creation on signup
- Protected routes based on auth state

### Startup Management
- Founders create and manage startup profiles
- Admin approval workflow (Pending → Approved / Rejected)
- Public startup listing with search
- Audit logs for all moderation actions

### Funding Rounds
- Founders create rounds for approved startups
- Target amount, minimum investment, deadline configuration
- Real-time progress tracking
- Auto-close when target is reached

### Investment Flow
- Investors browse open funding rounds
- Invest with amount validation against minimum and remaining
- Atomic Firestore transaction (prevents race conditions / double-spending)
- Investment recorded on Ethereum blockchain
- Blockchain receipt with transaction hash shown after success

### Blockchain Integration
- Smart contract `InvestmentLedger.sol` deployed on **Ethereum Sepolia testnet**
- Records every confirmed investment immutably on-chain
- `recordInvestment()` — called server-side after Firestore confirms
- `getInvestment()` — verify any investment by ID
- `getPlatformStats()` — aggregate stats on-chain
- Mock mode available for development without real ETH

### Admin Panel
- View all pending startups
- Approve or reject with optional moderation note
- Platform metrics (users, startups, investments, total raised)
- Immutable audit log for all moderation actions

### Dashboards
| Role | Dashboard Features |
|---|---|
| **Investor** | Open rounds, featured startups, quick actions, my investments |
| **Founder** | My startups with status, stats overview, create startup |
| **Admin** | Platform metrics, pending approvals, all startups list |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Frontend** | Flutter 3.19 (Android + iOS + Web) |
| **State Management** | Riverpod 2.x |
| **Routing** | go_router |
| **Backend** | Firebase (Auth + Firestore + Functions + Storage + Hosting) |
| **Cloud Functions** | TypeScript (Node 20) |
| **Validation** | Zod |
| **Blockchain** | Ethereum Sepolia + Solidity 0.8.19 + web3dart |
| **CI/CD** | GitHub Actions |
| **Version Control** | GitHub |

---

## Project Structure

```
venturelink/
├── apps/
│   ├── flutter_client/                 # Flutter app (Android + iOS + Web)
│   │   ├── lib/
│   │   │   ├── core/                   # Config, constants, routing, theme, utils
│   │   │   ├── features/               # Feature-first architecture
│   │   │   │   ├── auth/               # Login, register, forgot password
│   │   │   │   ├── dashboard/          # Role-based dashboards
│   │   │   │   ├── startups/           # Startup CRUD + listing
│   │   │   │   ├── funding_rounds/     # Round creation and detail
│   │   │   │   ├── investments/        # Invest flow + my investments
│   │   │   │   ├── profile/            # User profile management
│   │   │   │   └── admin/              # Admin moderation panel
│   │   │   ├── services/               # Firebase, Functions, Blockchain, Storage
│   │   │   └── shared/                 # Models, enums, reusable widgets
│   │   └── android/ ios/ web/          # Platform-specific files
│   │
│   └── firebase_backend/               # Firebase project configuration
│       ├── functions/                  # Cloud Functions (TypeScript)
│       │   └── src/
│       │       ├── startups/           # createStartup, updateStartup, moderateStartup
│       │       ├── rounds/             # createFundingRound
│       │       ├── investments/        # makeInvestment
│       │       ├── admin/              # getPlatformMetrics
│       │       ├── auth/               # onUserCreated trigger
│       │       └── utils/              # helpers, validation, healthCheck
│       ├── firestore.rules             # Security rules
│       └── firestore.indexes.json      # Composite indexes
│
├── smart_contract/
│   └── InvestmentLedger.sol            # Ethereum smart contract
│
├── docs/
│   └── production_checklist.md         # Production deployment guide
│
├── .github/
│   └── workflows/                      # GitHub Actions CI/CD
│       ├── flutter_ci.yml              # Flutter analyze + test + build
│       ├── functions_ci.yml            # Functions lint + build
│       ├── deploy_prod.yml             # Manual production deploy
│       └── preview_deploy.yml          # PR preview deployments
│
└── README.md
```

---

## Getting Started

### Prerequisites

| Tool | Version | Install |
|---|---|---|
| Flutter | 3.19+ | [flutter.dev](https://flutter.dev/docs/get-started/install) |
| Dart | 3.0+ | Included with Flutter |
| Node.js | 20+ | [nodejs.org](https://nodejs.org) |
| Firebase CLI | Latest | `npm install -g firebase-tools` |
| FlutterFire CLI | Latest | `dart pub global activate flutterfire_cli` |
| Git | Any | [git-scm.com](https://git-scm.com) |

### Clone the Repository

```bash
git clone https://github.com/14209-jpg/venturelink.git
cd venturelink
```

---

## Firebase Setup

### Step 1 — Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Click **Add Project** → name it `venturelink-dev`
3. Enable the following services:
   - **Authentication** → Email/Password ✅
   - **Firestore Database** → Start in test mode
   - **Storage** → Default bucket
   - **Functions** → Requires Blaze (pay-as-you-go) plan

### Step 2 — Configure Flutter App

```bash
cd apps/flutter_client

flutterfire configure \
  --project=venturelink-dev \
  --out=lib/core/config/firebase_options_dev.dart \
  --platforms=android,web \
  --android-package-name=com.company.venturelink
```

> ⚠️ Never commit `firebase_options_dev.dart` — it contains API keys. It is already in `.gitignore`.

### Step 3 — Deploy Firestore Rules and Indexes

```bash
cd apps/firebase_backend
firebase deploy --only firestore --project venturelink-dev
```

### Step 4 — Deploy Cloud Functions

```bash
cd apps/firebase_backend/functions
npm install
npm run build
cd ..
firebase deploy --only functions --project venturelink-dev
```

---

## Blockchain Setup

### Deploy the Smart Contract (Free — Testnet Only)

1. Open [Remix IDE](https://remix.ethereum.org)
2. Create new file → `InvestmentLedger.sol`
3. Paste the contract from `smart_contract/InvestmentLedger.sol`
4. Compile with Solidity **0.8.19**
5. Install [MetaMask](https://metamask.io) → Switch to **Sepolia testnet**
6. Get free Sepolia ETH from [Google Cloud Faucet](https://cloud.google.com/application/web3/faucet/ethereum/sepolia)
7. In Remix → Deploy tab → Environment: **Injected Provider (MetaMask)** → Deploy
8. Copy the deployed contract address

### Connect to Flutter App

Open `lib/services/blockchain_service.dart` and replace:

```dart
static const String _contractAddress =
    '0x0000000000000000000000000000000000000000';
```

With your deployed address:

```dart
static const String _contractAddress =
    '0xYOUR_CONTRACT_ADDRESS_HERE';
```

> The app works in **mock mode** without a deployed contract. A deterministic mock transaction hash is generated for demo purposes.

---

## Running the App

### Install Dependencies

```bash
# Flutter
cd apps/flutter_client
flutter pub get

# Cloud Functions
cd apps/firebase_backend/functions
npm install
```

### Run on Chrome (Recommended for Development)

```bash
cd apps/flutter_client
flutter run -d chrome -t lib/main_dev.dart
```

### Run on Android Device

```bash
flutter run -t lib/main_dev.dart
```

### Run on Android with Blockchain Enabled

```bash
flutter run -t lib/main_dev.dart \
  --dart-define=BLOCKCHAIN_PRIVATE_KEY=0xYOUR_SEPOLIA_PRIVATE_KEY
```

### Run Tests

```bash
# Flutter unit and widget tests
cd apps/flutter_client
flutter test

# Cloud Functions tests
cd apps/firebase_backend/functions
npm test
```

### Analyze Code

```bash
cd apps/flutter_client
flutter analyze
```

---

## Demo Accounts

Create these in **Firebase Console → Authentication** then set roles in **Firestore → users collection**.

| Role | Email | Password | Firestore role field |
|---|---|---|---|
| **Admin** | `admin@venturelink.com` | `Admin123!` | `admin` |
| **Founder** | `founder@venturelink.com` | `Founder123!` | `entrepreneur` |
| **Investor** | `investor@venturelink.com` | `Investor123!` | `investor` |

### Demo Workflow

1. Login as **Founder** → Create a startup → Wait for approval
2. Login as **Admin** → Go to Admin Panel → Approve the startup
3. Login as **Founder** → Go to your startup → Create a funding round
4. Login as **Investor** → Browse open rounds → Invest → See blockchain receipt
5. Login as **Admin** → View platform metrics

---

## Deployment

### Deploy Flutter Web

```bash
cd apps/flutter_client

# Build
flutter build web -t lib/main_dev.dart --release --web-renderer canvaskit

# Copy to hosting folder
mkdir -p ../firebase_backend/flutter_web
cp -r build/web/* ../firebase_backend/flutter_web/

# Deploy
cd ../firebase_backend
firebase deploy --only hosting --project venturelink-dev
```

Live URL: `https://venturelink-dev.web.app`

### Deploy Everything

```bash
cd apps/firebase_backend
firebase deploy --project venturelink-dev
```

### GitHub Actions (Automated CI/CD)

| Workflow | Trigger | Actions |
|---|---|---|
| `flutter_ci.yml` | Push to main/develop | Analyze, test, build web |
| `functions_ci.yml` | Push to functions folder | Lint, build TypeScript |
| `deploy_prod.yml` | Manual (type DEPLOY) | Deploy functions + hosting |
| `preview_deploy.yml` | Pull request | Deploy preview channel |

#### Required GitHub Secrets

| Secret | Value |
|---|---|
| `FIREBASE_PROJECT_ID` | `venturelink-dev` |
| `FIREBASE_SERVICE_ACCOUNT` | Contents of service account JSON |

---

## API Reference

All Cloud Functions use callable HTTPS format with consistent response envelope:

```json
{
  "success": true,
  "data": {},
  "message": "OK"
}
```

### Functions

| Function | Type | Auth Required | Role |
|---|---|---|---|
| `createStartup` | Callable | ✅ | entrepreneur |
| `updateStartup` | Callable | ✅ | entrepreneur / admin |
| `moderateStartup` | Callable | ✅ | admin |
| `createFundingRound` | Callable | ✅ | entrepreneur |
| `makeInvestment` | Callable | ✅ | investor |
| `getPlatformMetrics` | Callable | ✅ | admin |
| `onUserCreated` | Auth trigger | — | — |
| `healthCheck` | HTTP | ❌ | — |

### Health Check

```
GET https://us-central1-venturelink-dev.cloudfunctions.net/healthCheck
```

---

## Firestore Collections

| Collection | Description | Access |
|---|---|---|
| `users/{uid}` | User profiles and roles | Owner + Admin |
| `startups/{startupId}` | Startup listings | Public (approved) / Owner / Admin |
| `fundingRounds/{roundId}` | Funding rounds | Public read |
| `investments/{investmentId}` | Investment records | Investor (own) / Admin |
| `adminActionLogs/{logId}` | Moderation audit trail | Admin read only |

---

## Security

### Firestore Rules
- Public read only for **approved startups** and **open rounds**
- Founders can only modify their own resources
- Investors can only read their own investments
- Direct writes to `investments` and `adminActionLogs` are blocked — Cloud Functions only
- Admins have full access

### Cloud Functions
- All callable functions verify authentication
- Role checked from Firestore (source of truth)
- Atomic transactions used for investments
- Zod validation on all inputs

### Blockchain
- Only the platform admin wallet can call `recordInvestment()`
- All records are immutable once written
- Smart contract verified on Sourcify and Blockscout

### Environment Variables
Never commit these files:
```
lib/core/config/firebase_options_dev.dart
lib/core/config/firebase_options_prod.dart
android/app/google-services.json
ios/GoogleService-Info.plist
service-account.json
```

---

## Known Limitations

- Cloud Functions `createStartup` uses direct Firestore write as fallback (App Check not configured)
- Blockchain is on Sepolia testnet — not real ETH
- No Stripe payment integration (can be added via Cloud Functions)
- App Check not enabled (recommended for production)

---

## Production Checklist

See [`docs/production_checklist.md`](docs/production_checklist.md) for the full guide covering:

- [ ] Create separate prod Firebase project
- [ ] Tighten Firestore security rules
- [ ] Enable Firebase App Check
- [ ] Deploy smart contract to Ethereum Mainnet
- [ ] Set up monitoring and alerting
- [ ] Configure budget alerts in Firebase
- [ ] Rotate all API keys and service accounts
- [ ] Enable reCAPTCHA for authentication

---

## Project Stats

| Metric | Count |
|---|---|
| Flutter Dart files | ~72 |
| Cloud Function files | 10 |
| Solidity contract lines | ~100 |
| Firestore collections | 5 |
| Cloud Functions deployed | 8 |
| GitHub Actions workflows | 4 |
| App screens | 20+ |
| Total repo files | ~370 |

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

---

## Acknowledgements

- [Flutter](https://flutter.dev) — Cross-platform UI framework
- [Firebase](https://firebase.google.com) — Backend as a Service
- [Riverpod](https://riverpod.dev) — State management
- [go_router](https://pub.dev/packages/go_router) — Declarative routing
- [web3dart](https://pub.dev/packages/web3dart) — Ethereum integration
- [Remix IDE](https://remix.ethereum.org) — Smart contract development
- [OpenZeppelin](https://openzeppelin.com) — Smart contract security patterns

---

<div align="center">
  <strong>Built with ❤️ as a Final Year Computer Science Project</strong><br/>
  Funderaa — Connect. Fund. Grow.
</div>
