# Funderaa

> **The Ultimate Blockchain-Powered Startup Fundraising Ecosystem**  
> Bridging the gap between visionary founders and sophisticated investors through immutable transparency and premium user experience.

[![Flutter](https://img.shields.io/badge/Flutter-3.19-blue?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Backend-orange?logo=firebase&logoColor=white)](https://firebase.google.com)
[![Ethereum](https://img.shields.io/badge/Blockchain-Sepolia-purple?logo=ethereum&logoColor=white)](https://sepolia.etherscan.io)
[![TypeScript](https://img.shields.io/badge/Functions-TypeScript-blue?logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

---

## 📖 Table of Contents
- [Overview](#overview)
- [Tech Stack](#tech-stack)
- [Key Features](#key-features)
- [System Architecture](#system-architecture)
- [Detailed Getting Started](#detailed-getting-started)
- [Firebase Configuration](#firebase-configuration)
- [Blockchain Integration](#blockchain-integration)
- [Demo Walkthrough (A to Z)](#demo-walkthrough-a-to-z)
- [Role-Based Access Control](#role-based-access-control)
- [Project Structure](#project-structure)
- [Production Deployment](#production-deployment)
- [Troubleshooting](#troubleshooting)
- [Blockchain Workflow](#blockchain-workflow)
- [Support & Notifications](#support--notifications)

---

## 💎 Overview

**VentureLink (Funderaa)** is an enterprise-grade fundraising platform that allows startups (Founders) to list their ventures and investors to fund them. What sets it apart is the **dual-ledger system**: all critical investment data is stored in **Firebase** for high-speed access and mirrored on the **Ethereum Blockchain** for immutable, public verification.

### 🌟 Design Philosophy
Built with **FinTech-first aesthetics**, the application features:
- **Glassmorphism UI:** Modern, translucent elements for a premium feel.
- **Dynamic Dashboards:** Real-time metrics and charts.
- **Micro-animations:** Smooth transitions and feedback loops.
- **Dark/Light Harmony:** A sophisticated color palette designed for high-end financial tools.
- **Premium Onboarding:** Apple-inspired, minimalist animated entrance sequence for first-time users.

---

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| **Frontend** | Flutter 3.19 (Dart) |
| **State Management** | Riverpod 2.x |
| **Backend** | Firebase (Firestore, Auth, Functions, Storage) |
| **Blockchain** | Ethereum (Sepolia Testnet), Solidity 0.8.x, Web3Dart |
| **Cloud Logic** | Node.js (TypeScript) |
| **Database** | NoSQL (Firestore) with Composite Indexing |
| **AI & Inference** | Groq API (FundLi Chatbot) |

---

### 🛡️ Security & Identity
- **Enhanced Verification:** Dual-sided (Front/Back) ID verification for high-security profile validation.
- **Clear Guidelines:** Integrated instructions ensuring high-quality image submissions for faster review.
- **Spam Prevention:** Intelligent 3-try limit with a mandatory 24-hour cooldown period to maintain platform integrity.
- **Admin Moderation:** Dedicated review portal for administrators to verify identity documents manually.

---

## 🚀 Key Features

### 🏢 For Founders (Entrepreneurs)
- **Startup Portfolio:** Create and manage multiple startup profiles.
- **Funding Rounds:** Launch Seed, Series A, or custom rounds with target goals and equity offers.
- **Investor Tracking:** Real-time visibility into who is investing and how much.
- **Profit Vault:** Distribute profits back to investors directly through the blockchain.

### 💰 For Investors
- **Marketplace Explorer:** Discover vetted startups with high-fidelity "Venture Cards."
- **Immutable Receipts:** Every investment generates a blockchain transaction hash for auditability.
- **Portfolio Analytics:** Track your total investments and earnings across different startups.
- **Flexible Payments:** Support for Stripe, PayFast, and Manual Escrow (Bank Transfer/EasyPaisa).

### ⚖️ For Administrators
- **Moderation Panel:** Approve, Reject, or Request Changes for new startups.
- **Identity Review:** Secure interface to inspect user-submitted verification documents (Front/Back ID + Selfie).
- **Payment Clearing:** Verify manual payment proofs before triggering the blockchain ledger.
- **Platform Analytics:** Monitor total funds raised, active rounds, and user growth.
- **Global Broadcast:** Send real-time announcements to all platform users.

### 🤖 FundLi AI Assistant
- **Smart Guidance:** Integrated Groq-powered AI chatbot.
- **Contextual Help:** Get answers about platform features, fundraising strategies, and blockchain integration instantly.
- **Seamless Integration:** Dedicated floating chat interface with conversation history and branded avatar.

---

## 🏗 System Architecture

VentureLink follows a **Modular Feature-First Architecture**:

1.  **UI Layer:** Flutter widgets organized by feature (Auth, Dashboard, Startups).
2.  **Domain Layer:** Notifiers and Models that handle business logic.
3.  **Infrastructure Layer:** Repositories and Services (Firebase, Blockchain) that handle data persistence.
4.  **Cloud Functions:** Secure execution of sensitive tasks (e.g., verifying payments, updating platform stats).
5.  **Smart Contracts:** The source of truth for all investment records.

---

## 🚦 Detailed Getting Started

### Prerequisites
- **Flutter SDK:** 3.19.0 or higher
- **Dart SDK:** 3.0.0 or higher
- **Node.js:** 20.x or higher
- **Firebase CLI:** `npm install -g firebase-tools`
- **FlutterFire CLI:** `dart pub global activate flutterfire_cli`

### Installation Steps
1.  **Clone the Repo:**
    ```bash
    git clone https://github.com/14209-jpg/venturelink.git
    cd venturelink
    ```
2.  **Install Client Dependencies:**
    ```bash
    cd apps/flutter_client
    flutter pub get
    ```
3.  **Install Backend Dependencies:**
    ```bash
    cd ../../apps/firebase_backend/functions
    npm install
    ```

---

## 🔥 Firebase Configuration

### 1. Create Project
Go to the [Firebase Console](https://console.firebase.google.com/) and create a project named `venturelink-dev`.

### 2. Enable Services
- **Authentication:** Enable Email/Password.
- **Firestore:** Create a database in "Test Mode".
- **Storage:** Enable the default storage bucket.
- **Functions:** Upgrade to the "Blaze" plan (required for external API calls).

### 3. Deploy Infrastructure
```bash
cd apps/firebase_backend
# Deploy Rules and Indexes
firebase deploy --only firestore,storage
# Deploy Cloud Functions
firebase deploy --only functions
```

---

## 🔗 Blockchain Integration

VentureLink is pre-configured to work with the **Sepolia Testnet**.

### Deployed Contracts
- **InvestmentLedger:** `0xD7ACd2a9FD159E69Bb102A1ca21C9a3e3A5F771B`
- **ProfitVault:** `0xf8e81D47203A594245E36C48e151709F0C19fBe8`

### Custom Wallet Setup
To use your own wallet for transaction signing, pass it as a build argument:
```bash
flutter run --dart-define=BLOCKCHAIN_PRIVATE_KEY=0xYOUR_HEX_KEY
```

---

## 🎭 Demo Walkthrough (A to Z Guide)

To experience the full power of VentureLink, follow this end-to-end demo sequence:

### Phase 1: Security First (Profile Verification)
1.  **Start Verification:** Go to Profile ➔ Verify Identity.
2.  **Upload Documents:** Select "National ID Card" ➔ Upload **Front** and **Back** images (following the guidelines for clarity).
3.  **Take Selfie:** Capture a live selfie to match with the ID.
4.  **Admin Review:** Admin reviews the submission (Selfie + Front ID + Back ID) ➔ Click **Approve**.
5.  **Status Update:** Your profile is now "Verified," unlocking investment limits.

### Phase 2: The Founder's Vision
1.  **Sign Up** as an "Entrepreneur".
2.  **Create a Startup:** Fill in the premium registration form with business details, mission, and team size.
3.  **Submit for Review:** Your startup is now "Pending" and hidden from investors.

### Phase 3: The Administrator's Oversight
1.  **Login as Admin:** (Promote your account to `admin` in Firestore).
2.  **Approve Startup:** Go to the Admin Dashboard ➔ Startups ➔ Review the new submission ➔ Click **Approve**.
3.  **Broadcast:** Send a global notification "New high-potential startup listed!" to all users.

### Phase 4: The Funding Round
1.  **Back to Founder:** Go to your startup ➔ **Launch Funding Round**.
2.  **Set Goals:** Set a target amount (e.g., 50 ETH) and equity percentage.
3.  **Live Status:** The round is now visible on the Investor Dashboard.

### Phase 5: The Strategic Investment
1.  **Login as Investor:** Browse the "Venture Cards" on the dashboard.
2.  **Invest:** Select the new startup ➔ **Invest Now**.
3.  **Payment Proof:** Choose "Manual Escrow" ➔ Upload a bank receipt image ➔ Submit.
4.  **Admin Verification:** Admin reviews the receipt ➔ **Confirm Investment**.
5.  **On-Chain Ledger:** Watch the transaction hash appear! You now have an immutable receipt on Ethereum.

### Phase 6: Profit Distribution
1.  **Profit Declaration:** Admin or Founder calculates profits and the Admin marks the startup's status as **"Profit Available"**.
2.  **Investor Claim:** Investors see an **"Action Required"** alert in their Analytics dashboard and submit their payout details (e.g., EasyPaisa or Bank info).
3.  **Manual Payout & Verification:** Admin reviews the claims in the Profit Distribution hub, processes the manual payout, and records the Transaction Hash.
4.  **Immutable Record:** The system updates the investor's **Performance Snapshot** and logs the profit distribution on the blockchain.

---

## 🔐 Role-Based Access Control

Users are assigned roles in the `users` collection in Firestore:
- `investor`: Can browse and fund startups.
- `entrepreneur`: Can create startups and rounds.
- `admin`: Full platform oversight.

> [!IMPORTANT]
> To promote a user to Admin, find their document in Firestore and set `role: "admin"`.

---

## 📂 Project Structure

```text
venturelink/
├── apps/
│   ├── flutter_client/         # Mobile/Web Client (Flutter)
│   │   ├── lib/
│   │   │   ├── core/           # Config, Theme, Routing
│   │   │   ├── features/       # Modular features (Auth, Profile, Admin)
│   │   │   ├── services/       # Blockchain & Firebase logic
│   │   │   └── shared/         # Common widgets and models
│   │
│   ├── firebase_backend/       # Backend Infrastructure
│   │   ├── functions/          # Node.js TypeScript Functions
│   │   ├── firestore.rules     # Security rules for DB
│   │   └── firestore.indexes.json # Performance optimization
│   │
│   └── smart_contract/         # Solidity Source Code
```

---

## 🚀 Production Deployment

Before going live, ensure:
1.  **Rules Audit:** Ensure `firestore.rules` are set to production mode.
2.  **Environment Secrets:** Move all API keys to Firebase Secrets Manager or environment variables.
3.  **App Check:** Enable Firebase App Check to prevent unauthorized API access.
4.  **Audit Trail:** Verify that `adminActionLogs` are recording all moderation activities.

---

## ❓ Troubleshooting

**Q: "Permission Denied" in Firestore?**
A: Ensure you have deployed the rules using `firebase deploy --only firestore`.

**Q: "The query requires an index"?**
A: Click the link provided in the Flutter console to auto-generate the required composite index in the Firebase console.

**Q: Blockchain transaction fails?**
A: Ensure your Sepolia wallet has enough test ETH for gas fees. Use a [Sepolia Faucet](https://sepoliafaucet.com/) to top up.

---

## ⛓️ Blockchain Workflow

### Architecture: Audit Trail Model

Funderaa uses the blockchain as a tamper-proof public audit trail, not as a payment rail. No real money flows through smart contracts.

### What the blockchain records
1. Every confirmed investment via `InvestmentLedger.sol`
2. Every investor ownership stake via `ProfitVault.sol`
3. Every profit distribution after manual payout via `ProfitVault.sol`

### What happens manually
1. Investors pay via bank transfer or EasyPaisa
2. Admin verifies the payment screenshot and approves it
3. Founders pay out profits via bank transfer or EasyPaisa
4. Admin records the payout reference on blockchain

### Why this model
- Pakistani payment infrastructure is cash/mobile-money based
- Regulatory clarity: no unlicensed money transmission
- Blockchain provides the trust layer, not the payment layer
- Every record is publicly verifiable on Etherscan

### Deployed Contracts
- InvestmentLedger: `0xD7ACd2a9FD159E69Bb102A1ca21C9a3e3A5F771B`
    - Purpose: Records investment facts permanently
- ProfitVault: `0xf8e81D47203A594245E36C48e151709F0C19fBe8`
    - Purpose: Records ownership stakes and distribution proofs

---

## 📧 Support & Notifications

### Support Tickets
Investors and founders can submit **Help & Support** tickets from their profiles. 
- Tickets are stored in the `supportTickets` collection.
- Admins review and respond from the Admin Dashboard.
- Responses trigger an email reply to the user.

### Email System (Firebase Trigger Email)
Notifications are sent via the **Firebase Trigger Email** extension.
- **Collection:** `mail`
- **Fields:** `to`, `replyTo`, `message.subject`, `message.text`.
- **Configuration:** Requires SMTP/SendGrid credentials configured in the Firebase Console.

---

<div align="center">
  <strong>VentureLink — Empowering Innovation, Secured by Code.</strong><br/>
  Built with ❤️ as a Final Year Capstone Project.
</div>
