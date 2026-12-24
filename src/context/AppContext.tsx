import React, { createContext, useContext, useEffect, useState } from 'react';
import {
  DEMO_INVESTMENTS,
  DEMO_NOTIFICATIONS,
  DEMO_ROUNDS,
  DEMO_STARTUPS,
  DEMO_TICKETS,
  DEMO_USERS,
} from '../data/seedData';
import type {
  FundingRoundModel,
  InvestmentModel,
  NotificationModel,
  StartupModel,
  StartupStatus,
  SupportTicketModel,
  UserModel,
  UserRole,
} from '../types/funderaa';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signInWithPopup,
  signOut as firebaseSignOut,
} from 'firebase/auth';
import {
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
} from 'firebase/firestore';
import {
  auth,
  db,
  googleProvider,
  handleFirestoreError,
  OperationType,
} from '../lib/firebase';
import {
  calculateOwnershipBasisPoints,
  calculateOwnershipPercent,
  calculateProfitDistribution,
  generateSepoliaTxHash,
} from '../utils/calculators';

interface PersistedState {
  users: UserModel[];
  currentUserId: string | null;
  startups: StartupModel[];
  rounds: FundingRoundModel[];
  investments: InvestmentModel[];
  tickets: SupportTicketModel[];
  notifications: NotificationModel[];
}

const STORAGE_KEY = 'funderaa_web_state_v1';

function loadInitialState(): PersistedState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as PersistedState;
      if (parsed && Array.isArray(parsed.users) && Array.isArray(parsed.startups)) {
        const seedBannerMap = new Map(DEMO_STARTUPS.map((s) => [s.id, s.bannerUrl]));
        return {
          ...parsed,
          startups: parsed.startups.map((s) => ({
            ...s,
            bannerUrl: s.bannerUrl || seedBannerMap.get(s.id),
          })),
        };
      }
    }
  } catch {
    // Fallback to seed data
  }
  return {
    users: DEMO_USERS,
    currentUserId: null,
    startups: DEMO_STARTUPS,
    rounds: DEMO_ROUNDS,
    investments: DEMO_INVESTMENTS,
    tickets: DEMO_TICKETS,
    notifications: DEMO_NOTIFICATIONS,
  };
}

type FsDoc = Record<string, unknown>;

export type FsRow = { id: string; data: FsDoc };

const asString = (value: unknown, fallback = ''): string =>
  typeof value === 'string' ? value : fallback;

const asNumber = (value: unknown, fallback = 0): number =>
  typeof value === 'number' && Number.isFinite(value) ? value : fallback;

const asBool = (value: unknown, fallback = false): boolean =>
  typeof value === 'boolean' ? value : fallback;

const asIso = (value: unknown): string => {
  if (typeof value === 'string') return value;
  if (value && typeof value === 'object') {
    const withToDate = value as { toDate?: () => Date };
    if (typeof withToDate.toDate === 'function') {
      try {
        return withToDate.toDate().toISOString();
      } catch {
        return '';
      }
    }
  }
  return '';
};

const asStringArray = (value: unknown): string[] =>
  Array.isArray(value) ? value.filter((entry): entry is string => typeof entry === 'string') : [];

export const sortByCreatedAtDesc = <T extends { createdAt: string }>(items: T[]): T[] =>
  [...items].sort((a, b) => (a.createdAt < b.createdAt ? 1 : -1));

const isRecord = (value: unknown): value is FsDoc =>
  Boolean(value) && typeof value === 'object' && !Array.isArray(value);

const mapUserRole = (value: unknown, fallback: UserRole): UserRole =>
  value === 'investor' || value === 'entrepreneur' || value === 'admin' ? value : fallback;

const mapVerificationStatus = (value: unknown): UserModel['verificationStatus'] =>
  value === 'pending' || value === 'verified' || value === 'rejected' ? value : 'unverified';

const mapStartupStatus = (value: unknown): StartupStatus => {
  if (value === 'approved' || value === 'rejected' || value === 'changes_requested') return value;
  return 'pending';
};

export function mapUser(uid: string, data: FsDoc): UserModel {
  const email = asString(data.email);
  const verificationStatus = mapVerificationStatus(data.verificationStatus);
  return {
    uid: asString(data.uid, uid),
    email,
    displayName: asString(data.displayName, email.split('@')[0] || 'User'),
    role: mapUserRole(data.role, 'investor'),
    isVerified: asBool(data.isVerified, verificationStatus === 'verified'),
    verificationStatus,
    verificationRejectionReason:
      typeof data.verificationRejectionReason === 'string'
        ? data.verificationRejectionReason
        : undefined,
    verificationAttempts: asNumber(data.verificationAttempts, 0),
    walletAddress: typeof data.walletAddress === 'string' ? data.walletAddress : undefined,
    emailVerified: asBool(data.emailVerified, false),
    createdAt: asIso(data.createdAt) || new Date().toISOString(),
  };
}

export function mapStartup(id: string, data: FsDoc): StartupModel {
  const targetAmount = asNumber(data.targetAmount);
  const equityOffered = asNumber(data.equityOffered);
  const valuation =
    asNumber(data.valuation) ||
    (equityOffered > 0 ? Math.round((targetAmount * 100) / equityOffered) : 0);
  const createdAt = asIso(data.createdAt) || new Date().toISOString();
  return {
    id: asString(data.id, id),
    startupNumber: asString(data.startupNumber),
    founderId: asString(data.founderId),
    founderName: asString(data.founderName, 'Founder'),
    name: asString(data.name, 'Untitled startup'),
    description: asString(data.description),
    industry: asString(data.industry),
    website: typeof data.website === 'string' && data.website ? data.website : undefined,
    location: asString(data.location),
    teamSize: asNumber(data.teamSize),
    status: mapStartupStatus(data.status),
    rejectionReason: typeof data.rejectionReason === 'string' ? data.rejectionReason : undefined,
    adminNotes: typeof data.adminNotes === 'string' ? data.adminNotes : undefined,
    businessRegNumber:
      typeof data.businessRegNumber === 'string' ? data.businessRegNumber : undefined,
    countryOfRegistration:
      typeof data.countryOfRegistration === 'string' ? data.countryOfRegistration : undefined,
    yearFounded: typeof data.yearFounded === 'number' ? data.yearFounded : undefined,
    businessType: typeof data.businessType === 'string' ? data.businessType : undefined,
    currentStage: asString(data.currentStage),
    monthlyRevenue: typeof data.monthlyRevenue === 'string' ? data.monthlyRevenue : undefined,
    customerCount: typeof data.customerCount === 'number' ? data.customerCount : undefined,
    targetAmount,
    equityOffered,
    valuation,
    availableProfitPoolUsd:
      typeof data.availableProfitPoolUsd === 'number' ? data.availableProfitPoolUsd : undefined,
    riskScore: asNumber(data.riskScore),
    riskFlags: asStringArray(data.riskFlags),
    documentsVerified: asBool(data.documentsVerified),
    createdAt,
    updatedAt: asIso(data.updatedAt) || createdAt,
  };
}

export function mapRound(id: string, data: FsDoc): FundingRoundModel {
  const status = data.status === 'open' || data.status === 'funded' ? data.status : 'closed';
  const settlementStatus =
    data.settlementStatus === 'releasing' || data.settlementStatus === 'released'
      ? data.settlementStatus
      : 'unreleased';
  const createdAt = asIso(data.createdAt) || new Date().toISOString();
  return {
    id: asString(data.id, id),
    startupId: asString(data.startupId),
    startupName: asString(data.startupName),
    founderId: asString(data.founderId),
    title: asString(data.title, 'Funding round'),
    targetAmount: asNumber(data.targetAmount),
    raisedAmount: asNumber(data.raisedAmount),
    minInvestment: asNumber(data.minInvestment),
    status,
    deadline: asIso(data.deadline) || createdAt,
    investorCount: asNumber(data.investorCount),
    valuation: asNumber(data.valuation),
    settlementStatus,
    totalDistributedUsd: asNumber(data.totalDistributedUsd),
    distributionCount: asNumber(data.distributionCount),
    lastDistributionAt: asIso(data.lastDistributionAt) || undefined,
    createdAt,
  };
}

export function mapInvestment(id: string, data: FsDoc): InvestmentModel {
  const rawPaymentStatus = data.paymentStatus;
  const paymentStatus: InvestmentModel['paymentStatus'] =
    rawPaymentStatus === 'under_review' || rawPaymentStatus === 'rejected' || rawPaymentStatus === 'released'
      ? rawPaymentStatus
      : rawPaymentStatus === 'approved' || rawPaymentStatus === 'committed'
        ? 'approved'
        : 'awaiting_transfer';

  const rawStatus = data.status;
  const status: InvestmentModel['status'] =
    rawStatus === 'in_escrow' ||
    rawStatus === 'confirmed' ||
    rawStatus === 'failed' ||
    rawStatus === 'refunded'
      ? rawStatus
      : 'pending';

  const rawMethod = data.paymentMethod;
  const paymentRail: 'safepay' | 'manual' = data.paymentRail === 'safepay' ? 'safepay' : 'manual';
  const paymentMethod: InvestmentModel['paymentMethod'] =
    rawMethod === 'manual_bank' || rawMethod === 'easypaisa' || rawMethod === 'stripe_card' || rawMethod === 'safepay'
      ? rawMethod
      : paymentRail === 'safepay'
        ? 'safepay'
        : 'manual_bank';

  const settlement = data.escrowStatus;
  const escrowStatus: InvestmentModel['escrowStatus'] =
    settlement === 'held' || settlement === 'released' || settlement === 'refunded'
      ? settlement
      : paymentStatus === 'approved'
        ? 'held'
        : 'pending';

  const createdAt = asIso(data.createdAt) || asIso(data.updatedAt) || new Date().toISOString();
  return {
    id: asString(data.id, id),
    investorId: asString(data.investorId, asString(data.userId)),
    investorName: asString(data.investorName, 'Investor'),
    startupId: asString(data.startupId),
    startupName: asString(data.startupName),
    roundId: asString(data.roundId),
    roundTitle: asString(data.roundTitle, asString(data.startupName)),
    amount: asNumber(data.amount, asNumber(data.amountPkr)),
    status,
    paymentMethod,
    paymentRail,
    trackerToken: typeof data.trackerToken === 'string' ? data.trackerToken : undefined,
    verifiedAt: asIso(data.verifiedAt) || undefined,
    paymentReference:
      asString(data.paymentReference) ||
      asString(data.referenceCode) ||
      asString(data.paymentSubmissionId) ||
      asString(data.trackerToken) ||
      '—',
    paymentStatus,
    escrowStatus,
    blockchainTxHash:
      typeof data.blockchainTxHash === 'string' ? data.blockchainTxHash : undefined,
    ownershipPercent:
      typeof data.ownershipPercent === 'number' ? data.ownershipPercent : undefined,
    ownershipBasisPoints:
      typeof data.ownershipBasisPoints === 'number' ? data.ownershipBasisPoints : undefined,
    distributionStatus:
      typeof data.distributionStatus === 'string'
        ? (data.distributionStatus as InvestmentModel['distributionStatus'])
        : undefined,
    profitAmountUsd:
      typeof data.profitAmountUsd === 'number' ? data.profitAmountUsd : undefined,
    profitDeclaredAt: asIso(data.profitDeclaredAt) || undefined,
    profitAlertDismissed: asBool(data.profitAlertDismissed, false),
    createdAt,
  };
}

export function mapNotification(id: string, data: FsDoc): NotificationModel {
  const type =
    data.type === 'success' || data.type === 'warning' || data.type === 'info' ? data.type : 'info';
  const metadata = isRecord(data.data) ? data.data : isRecord(data.metadata) ? data.metadata : {};
  const recipient = asString(data.userId);
  return {
    id: asString(data.id, id),
    title: asString(data.title, 'Notification'),
    body: asString(data.body) || asString(data.message),
    type,
    read: asBool(data.read, false),
    recipientId: recipient && recipient !== 'admin_broadcast' ? recipient : undefined,
    recipientRole: recipient === 'admin_broadcast' ? 'admin' : undefined,
    startupId: asString(metadata.startupId) || undefined,
    investmentId: asString(metadata.investmentId) || asString(data.investmentId) || undefined,
    createdAt: asIso(data.createdAt) || new Date().toISOString(),
  };
}

interface CreateStartupInput {
  name: string;
  industry: string;
  location: string;
  currentStage: string;
  teamSize: number;
  targetAmount: number;
  equityOffered: number;
  valuation: number;
  website: string;
  bannerUrl: string;
  businessRegNumber?: string;
  countryOfRegistration?: string;
  yearFounded?: number;
  businessType?: string;
  monthlyRevenue?: string;
  customerCount?: number;
  useOfFunds?: Record<string, number>;
  documentsVerified?: boolean;
  description: string;
}

interface CreateRoundInput {
  startupId: string;
  title: string;
  targetAmount: number;
  minInvestment: number;
  equityOffered?: number;
  deadlineDays: number;
}

interface InvestInput {
  roundId: string;
  amount: number;
  paymentMethod: 'manual_bank' | 'easypaisa' | 'stripe_card' | 'safepay';
  paymentReference: string;
  paymentRail?: 'safepay' | 'manual';
  trackerToken?: string;
}

interface AppContextValue {
  users: UserModel[];
  currentUser: UserModel | null;
  startups: StartupModel[];
  rounds: FundingRoundModel[];
  investments: InvestmentModel[];
  tickets: SupportTicketModel[];
  notifications: NotificationModel[];
  unreadNotificationsCount: number;

  loginWithEmail: (
    email: string,
    password: string,
  ) => Promise<{
    ok: boolean;
    error?: string;
    requiresVerification?: boolean;
    email?: string;
    demoCode?: string;
  }>;
  loginAsRole: (role: UserRole) => void;
  loginWithGoogle: (preferredRole?: 'investor' | 'entrepreneur') => Promise<{
    ok: boolean;
    error?: string;
  }>;
  registerUser: (input: {
    displayName: string;
    email: string;
    password: string;
    role: UserRole;
  }) => {
    ok: boolean;
    error?: string;
    requiresVerification?: boolean;
    email?: string;
    verificationCode?: string;
  };
  verifyEmailCode: (email: string, code: string) => { ok: boolean; error?: string };
  resendVerificationCode: (email: string) => { ok: boolean; code?: string; error?: string };
  logout: () => void;

  updateProfile: (input: { displayName?: string; walletAddress?: string }) => void;
  submitKycVerification: (input: {
    idType: string;
    frontFileName: string;
    backFileName: string;
    selfieFileName: string;
  }) => void;

  createStartup: (input: CreateStartupInput) => StartupModel | null;
  moderateStartup: (startupId: string, status: StartupStatus, notes?: string) => void;
  deleteStartup: (startupId: string, mode?: 'archive' | 'delete') => void;
  createFundingRound: (input: CreateRoundInput) => FundingRoundModel | null;
  closeFundingRound: (roundId: string) => void;

  submitInvestment: (input: InvestInput) => InvestmentModel | null;
  reviewPaymentSubmission: (investmentId: string, approve: boolean) => void;
  reviewUserVerification: (userId: string, approve: boolean, rejectionReason?: string) => void;

  initiateProfitDistribution: (roundId: string, profitPoolUsd: number) => boolean;
  releaseStartupProfits: (
    startupId: string,
    profitPoolUsd: number,
    roundId?: string,
  ) => { ok: boolean; notifiedCount: number; emails: string[] };
  submitProfitClaim: (
    investmentId: string,
    payoutDetails: { method: string; accountTitle: string; accountNumber: string; bankName?: string },
  ) => void;
  dismissProfitPopup: (investmentId: string) => void;
  completeProfitPayout: (investmentId: string, payoutReference: string) => void;

  createSupportTicket: (subject: string, message: string) => void;
  respondToTicket: (ticketId: string, response: string) => void;
  markNotificationsRead: () => void;
  broadcastNotification: (title: string, body: string) => void;
  resetDemoData: () => void;
}

const AppContext = createContext<AppContextValue | null>(null);

export function AppProvider({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<PersistedState>(loadInitialState);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (firebaseUser) => {
      if (!firebaseUser || !firebaseUser.email) return;
      const email = firebaseUser.email.toLowerCase();
      setState((prev) => {
        const exists = prev.users.some((u) => u.uid === firebaseUser.uid || u.email.toLowerCase() === email);
        if (exists) return prev;
        const hydrated: UserModel = {
          uid: firebaseUser.uid,
          email,
          displayName: firebaseUser.displayName || email.split('@')[0],
          role: 'investor',
          emailVerified: firebaseUser.emailVerified,
          isVerified: false,
          verificationStatus: 'unverified',
          verificationAttempts: 0,
          createdAt: new Date().toISOString(),
        };
        return {
          ...prev,
          users: [hydrated, ...prev.users],
        };
      });
    });
    return unsubscribe;
  }, []);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // Ignore storage quota errors
    }
  }, [state]);

  const currentUser =
    state.users.find((u) => u.uid === state.currentUserId) ?? null;

  const generateOtpCode = () =>
    String(Math.floor(100000 + Math.random() * 900000));

  const loginWithEmail = async (email: string, password: string) => {
    const normalized = email.trim().toLowerCase();
    if (!normalized || !password.trim()) {
      return { ok: false, error: 'Please enter both email and password.' };
    }

    try {
      const credential = await signInWithEmailAndPassword(auth, normalized, password);
      const fbUser = credential.user;
      const displayName = (fbUser.displayName?.trim() || normalized.split('@')[0]).slice(0, 100);
      const userDocPath = `users/${fbUser.uid}`;

      let profile: Record<string, unknown> | null = null;
      try {
        const snapshot = await getDoc(doc(db, 'users', fbUser.uid));
        if (snapshot.exists()) {
          profile = snapshot.data();
        }
      } catch (fsErr) {
        handleFirestoreError(fsErr, OperationType.GET, userDocPath);
      }

      setState((prev) => {
        const existingLocal = prev.users.find(
          (u) => u.uid === fbUser.uid || u.email.toLowerCase() === normalized,
        );
        const nowIso = new Date().toISOString();
        const profileRole = profile?.role;
        const resolvedRole: UserRole =
          profileRole === 'investor' || profileRole === 'entrepreneur' || profileRole === 'admin'
            ? profileRole
            : (existingLocal?.role ?? 'investor');
        const resolvedName =
          typeof profile?.displayName === 'string' && profile.displayName.trim()
            ? profile.displayName
            : existingLocal?.displayName || displayName;

        if (existingLocal) {
          return {
            ...prev,
            users: prev.users.map((u) =>
              u.uid === existingLocal.uid
                ? {
                    ...u,
                    uid: fbUser.uid,
                    displayName: resolvedName,
                    role: resolvedRole,
                    emailVerified: fbUser.emailVerified,
                  }
                : u,
            ),
            currentUserId: fbUser.uid,
          };
        }

        const newUser: UserModel = {
          uid: fbUser.uid,
          email: normalized,
          displayName: resolvedName,
          role: resolvedRole,
          emailVerified: fbUser.emailVerified,
          isVerified: false,
          verificationStatus: 'unverified',
          verificationAttempts: 0,
          createdAt: nowIso,
        };
        return {
          ...prev,
          users: [newUser, ...prev.users],
          currentUserId: newUser.uid,
        };
      });

      return { ok: true };
    } catch (err: unknown) {
      const code =
        typeof err === 'object' && err !== null && 'code' in err
          ? String((err as { code: unknown }).code)
          : '';
      if (code === 'auth/invalid-credential') {
        return { ok: false, error: 'Incorrect email or password. Please try again.' };
      }
      if (code === 'auth/wrong-password') {
        return { ok: false, error: 'Incorrect password. Please try again.' };
      }
      if (code === 'auth/user-not-found') {
        return { ok: false, error: 'No account found for this email address.' };
      }
      if (code === 'auth/invalid-email') {
        return { ok: false, error: 'Please enter a valid email address.' };
      }
      if (code === 'auth/too-many-requests') {
        return { ok: false, error: 'Too many attempts. Please try again later.' };
      }
      if (code === 'auth/invalid-api-key' || code === 'auth/configuration-not-found') {
        return { ok: false, error: 'Sign-in is not configured correctly. Please contact support.' };
      }
      const message = err instanceof Error ? err.message : 'Unable to sign in right now.';
      return { ok: false, error: message };
    }
  };

  const loginAsRole = (role: UserRole) => {
    const target =
      state.users.find((u) => u.role === role) ??
      state.users[0];
    setState((prev) => ({ ...prev, currentUserId: target.uid }));
  };

  const loginWithGoogle = async (preferredRole: 'investor' | 'entrepreneur' = 'investor') => {
    try {
      const credential = await signInWithPopup(auth, googleProvider);
      const fbUser = credential.user;
      const email = fbUser.email?.trim().toLowerCase();
      if (!email) {
        return { ok: false, error: 'Google account did not return an email address.' };
      }

      const displayName = (fbUser.displayName?.trim() || email.split('@')[0]).slice(0, 100);
      const userDocPath = `users/${fbUser.uid}`;
      const userRef = doc(db, 'users', fbUser.uid);

      let resolvedRole: UserRole = preferredRole;

      try {
        const snapshot = await getDoc(userRef);
        if (snapshot.exists()) {
          const data = snapshot.data();
          if (data.role === 'investor' || data.role === 'entrepreneur' || data.role === 'admin') {
            resolvedRole = data.role;
          }
        } else {
          const payload: Record<string, unknown> = {
            uid: fbUser.uid,
            email,
            displayName,
            role: preferredRole,
            emailVerified: fbUser.emailVerified,
            authProvider: 'google',
            createdAt: serverTimestamp(),
            updatedAt: serverTimestamp(),
          };
          if (fbUser.photoURL && fbUser.photoURL.length <= 512) {
            payload.photoUrl = fbUser.photoURL;
          }
          await setDoc(userRef, payload);
        }
      } catch (fsErr) {
        handleFirestoreError(fsErr, OperationType.WRITE, userDocPath);
      }

      setState((prev) => {
        const existingLocal = prev.users.find(
          (u) => u.uid === fbUser.uid || u.email.toLowerCase() === email,
        );
        const nowIso = new Date().toISOString();
        if (existingLocal) {
          return {
            ...prev,
            users: prev.users.map((u) =>
              u.uid === existingLocal.uid
                ? {
                    ...u,
                    displayName: existingLocal.displayName || displayName,
                    role: resolvedRole,
                    emailVerified: true,
                  }
                : u,
            ),
            currentUserId: existingLocal.uid,
          };
        }

        const newUser: UserModel = {
          uid: fbUser.uid,
          email,
          displayName,
          role: resolvedRole,
          emailVerified: fbUser.emailVerified,
          isVerified: false,
          verificationStatus: 'unverified',
          verificationAttempts: 0,
          createdAt: nowIso,
        };
        return {
          ...prev,
          users: [newUser, ...prev.users],
          currentUserId: newUser.uid,
          notifications: [
            {
              id: `notif-${Date.now()}`,
              title: 'Signed in with Google',
              body: `Welcome to Funderaa, ${displayName}. Your account (${email}) is connected.`,
              type: 'success',
              read: false,
              recipientId: newUser.uid,
              createdAt: nowIso,
            },
            ...prev.notifications,
          ],
        };
      });

      return { ok: true };
    } catch (err: unknown) {
      const code = typeof err === 'object' && err !== null && 'code' in err ? String((err as { code: unknown }).code) : '';
      if (code === 'auth/popup-closed-by-user' || code === 'auth/cancelled-popup-request') {
        return { ok: false, error: 'Google sign-in was canceled before completion.' };
      }
      if (code === 'auth/popup-blocked') {
        return { ok: false, error: 'Popup was blocked by your browser. Please allow popups and try again.' };
      }
      const message = err instanceof Error ? err.message : 'Unable to sign in with Google right now.';
      return { ok: false, error: message };
    }
  };

  const registerUser = ({
    displayName,
    email,
    password,
    role,
  }: {
    displayName: string;
    email: string;
    password: string;
    role: UserRole;
  }) => {
    const normalized = email.trim().toLowerCase();
    const existing = state.users.find((u) => u.email.toLowerCase() === normalized);
    if (existing && existing.emailVerified !== false) {
      return { ok: false, error: 'An account with this email already exists.' };
    }

    const code = generateOtpCode();
    const nowIso = new Date().toISOString();

    if (existing && existing.emailVerified === false) {
      setState((prev) => ({
        ...prev,
        users: prev.users.map((u) =>
          u.uid === existing.uid
            ? {
                ...u,
                displayName: displayName.trim() || normalized.split('@')[0],
                password,
                role,
                emailVerificationCode: code,
                emailVerificationSentAt: nowIso,
              }
            : u,
        ),
      }));
      return {
        ok: true,
        requiresVerification: true,
        email: normalized,
        verificationCode: code,
      };
    }

    const newUser: UserModel = {
      uid: `user-${Date.now()}`,
      email: normalized,
      displayName: displayName.trim() || normalized.split('@')[0],
      role,
      password,
      emailVerified: false,
      emailVerificationCode: code,
      emailVerificationSentAt: nowIso,
      isVerified: false,
      verificationStatus: 'unverified',
      verificationAttempts: 0,
      createdAt: nowIso,
    };
    setState((prev) => ({
      ...prev,
      users: [newUser, ...prev.users],
    }));
    return {
      ok: true,
      requiresVerification: true,
      email: normalized,
      verificationCode: code,
    };
  };

  const verifyEmailCode = (email: string, code: string) => {
    const normalized = email.trim().toLowerCase();
    const cleanCode = code.trim();
    const target = state.users.find((u) => u.email.toLowerCase() === normalized);
    if (!target) {
      return { ok: false, error: 'Account not found for verification.' };
    }
    if (!cleanCode || cleanCode.length !== 6) {
      return { ok: false, error: 'Please enter the full 6-digit verification code.' };
    }
    if (target.emailVerificationCode !== cleanCode) {
      return { ok: false, error: 'Invalid verification code. Please check your inbox preview and try again.' };
    }

    const nowIso = new Date().toISOString();
    setState((prev) => ({
      ...prev,
      users: prev.users.map((u) =>
        u.uid === target.uid
          ? {
              ...u,
              emailVerified: true,
              emailVerificationCode: undefined,
            }
          : u,
      ),
      currentUserId: target.uid,
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'Email Verified & Account Activated',
          body: `Welcome to Funderaa, ${target.displayName}. Your email ${target.email} is confirmed.`,
          type: 'success',
          read: false,
          recipientId: target.uid,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
    return { ok: true };
  };

  const resendVerificationCode = (email: string) => {
    const normalized = email.trim().toLowerCase();
    const target = state.users.find((u) => u.email.toLowerCase() === normalized);
    if (!target) {
      return { ok: false, error: 'Account not found.' };
    }
    const newCode = generateOtpCode();
    setState((prev) => ({
      ...prev,
      users: prev.users.map((u) =>
        u.uid === target.uid
          ? {
              ...u,
              emailVerificationCode: newCode,
              emailVerificationSentAt: new Date().toISOString(),
            }
          : u,
      ),
    }));
    return { ok: true, code: newCode };
  };

  const logout = () => {
    void firebaseSignOut(auth).catch(() => {
      // Ignore sign-out errors when user used local email login
    });
    setState((prev) => ({ ...prev, currentUserId: null }));
  };

  const updateProfile = (input: { displayName?: string; walletAddress?: string }) => {
    if (!currentUser) return;
    setState((prev) => ({
      ...prev,
      users: prev.users.map((u) =>
        u.uid === currentUser.uid
          ? {
              ...u,
              displayName: input.displayName ?? u.displayName,
              walletAddress:
                input.walletAddress !== undefined ? input.walletAddress : u.walletAddress,
            }
          : u,
      ),
    }));
  };

  const submitKycVerification = (input: {
    idType: string;
    frontFileName: string;
    backFileName: string;
    selfieFileName: string;
  }) => {
    if (!currentUser) return;
    setState((prev) => ({
      ...prev,
      users: prev.users.map((u) =>
        u.uid === currentUser.uid
          ? {
              ...u,
              verificationStatus: 'pending',
              verificationIdType: input.idType,
              verificationIdFrontName: input.frontFileName,
              verificationIdBackName: input.backFileName,
              verificationSelfieName: input.selfieFileName,
              verificationSubmittedAt: new Date().toISOString(),
              verificationAttempts: (u.verificationAttempts || 0) + 1,
              verificationRejectionReason: undefined,
            }
          : u,
      ),
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'KYC Submission Received',
          body: 'Your identity verification documents have been queued for admin review.',
          type: 'info',
          read: false,
          createdAt: new Date().toISOString(),
        },
        ...prev.notifications,
      ],
    }));
  };

  const createStartup = (input: CreateStartupInput): StartupModel | null => {
    if (!currentUser) return null;
    const nowIso = new Date().toISOString();
    const num = Math.floor(105000 + Math.random() * 89000);
    const riskFlags: string[] = [];
    let riskScore = 10;
    if (!currentUser.isVerified) {
      riskFlags.push('Founder KYC Pending');
      riskScore += 18;
    }
    if (!input.documentsVerified) {
      riskFlags.push('Documents Unconfirmed');
      riskScore += 15;
    }
    if (!input.businessRegNumber?.trim()) {
      riskFlags.push('Missing Registration #');
      riskScore += 12;
    }
    const revText = (input.monthlyRevenue ?? '').toLowerCase();
    if (!revText || revText.includes('pre-revenue') || revText === '$0' || revText === '0') {
      riskFlags.push('Pre-Revenue Stage');
      riskScore += 10;
    }
    if ((input.customerCount ?? 0) === 0) {
      riskFlags.push('No Active Customers Yet');
      riskScore += 8;
    }
    if (input.currentStage === 'Pre-Seed') {
      riskScore += 5;
    }
    riskScore = Math.min(95, riskScore);

    const startup: StartupModel = {
      id: `startup-${Date.now()}`,
      startupNumber: `FDR-${num}`,
      founderId: currentUser.uid,
      founderName: currentUser.displayName,
      name: input.name,
      industry: input.industry,
      location: input.location,
      currentStage: input.currentStage,
      teamSize: input.teamSize,
      targetAmount: input.targetAmount,
      equityOffered: input.equityOffered,
      valuation: input.valuation,
      website: input.website,
      bannerUrl: input.bannerUrl,
      businessRegNumber: input.businessRegNumber,
      countryOfRegistration: input.countryOfRegistration,
      yearFounded: input.yearFounded,
      businessType: input.businessType,
      monthlyRevenue: input.monthlyRevenue,
      customerCount: input.customerCount,
      useOfFunds: input.useOfFunds,
      description: input.description,
      status: 'pending',
      riskScore,
      riskFlags,
      documentsVerified: Boolean(input.documentsVerified),
      createdAt: nowIso,
      updatedAt: nowIso,
    };
    setState((prev) => ({
      ...prev,
      startups: [startup, ...prev.startups],
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'Startup Submitted for Review',
          body: `${startup.name} (${startup.startupNumber}) is pending admin moderation.`,
          type: 'info',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
    return startup;
  };

  const moderateStartup = (startupId: string, status: StartupStatus, notes?: string) => {
    const target = state.startups.find((s) => s.id === startupId);
    if (!target) return;
    const nowIso = new Date().toISOString();
    const labelMap: Record<StartupStatus, string> = {
      pending: 'Pending Review',
      approved: 'Approved',
      rejected: 'Rejected',
      changes_requested: 'Changes Requested',
      suspended: 'Suspended',
      archived: 'Archived',
    };
    setState((prev) => ({
      ...prev,
      startups: prev.startups.map((s) =>
        s.id === startupId
          ? {
              ...s,
              status,
              adminNotes: notes ?? s.adminNotes,
              rejectionReason: status === 'rejected' ? notes : undefined,
              updatedAt: nowIso,
            }
          : s,
      ),
      rounds:
        status === 'archived'
          ? prev.rounds.map((r) =>
              r.startupId === startupId && r.status === 'open'
                ? { ...r, status: 'closed' }
                : r,
            )
          : prev.rounds,
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: `Startup ${labelMap[status]}`,
          body: `${target.name} moderation status updated to ${status.replace('_', ' ')}.`,
          type: status === 'approved' ? 'success' : 'warning',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
  };

  const deleteStartup = (startupId: string, mode: 'archive' | 'delete' = 'archive') => {
    const target = state.startups.find((s) => s.id === startupId);
    if (!target) return;
    const nowIso = new Date().toISOString();
    if (mode === 'delete') {
      setState((prev) => ({
        ...prev,
        startups: prev.startups.filter((s) => s.id !== startupId),
        rounds: prev.rounds.map((r) =>
          r.startupId === startupId && r.status === 'open'
            ? { ...r, status: 'closed' }
            : r,
        ),
        notifications: [
          {
            id: `notif-${Date.now()}`,
            title: 'Startup Removed',
            body: `${target.name} (${target.startupNumber}) was permanently removed from the platform.`,
            type: 'warning',
            read: false,
            createdAt: nowIso,
          },
          ...prev.notifications,
        ],
      }));
      return;
    }
    moderateStartup(startupId, 'archived', 'Archived by admin');
  };

  const createFundingRound = (input: CreateRoundInput): FundingRoundModel | null => {
    if (!currentUser) return null;
    const startup = state.startups.find((s) => s.id === input.startupId);
    if (!startup || startup.status !== 'approved') return null;

    const isAdmin = currentUser.role === 'admin';
    const isVerifiedOwner =
      currentUser.role === 'entrepreneur' &&
      currentUser.isVerified &&
      startup.founderId === currentUser.uid;
    if (!isAdmin && !isVerifiedOwner) {
      return null;
    }
    const nowIso = new Date().toISOString();
    const resolvedEquity =
      typeof input.equityOffered === 'number' && input.equityOffered > 0
        ? input.equityOffered
        : startup.equityOffered;
    const round: FundingRoundModel = {
      id: `round-${Date.now()}`,
      startupId: startup.id,
      startupName: startup.name,
      founderId: startup.founderId,
      title: input.title,
      targetAmount: input.targetAmount,
      raisedAmount: 0,
      minInvestment: input.minInvestment,
      status: 'open',
      deadline: new Date(Date.now() + input.deadlineDays * 86400000).toISOString(),
      investorCount: 0,
      valuation: startup.valuation,
      equityOffered: resolvedEquity,
      settlementStatus: 'unreleased',
      totalDistributedUsd: 0,
      distributionCount: 0,
      createdAt: nowIso,
    };
    setState((prev) => ({
      ...prev,
      startups: prev.startups.map((s) =>
        s.id === startup.id && resolvedEquity !== s.equityOffered
          ? { ...s, equityOffered: resolvedEquity, updatedAt: nowIso }
          : s,
      ),
      rounds: [round, ...prev.rounds],
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'Funding Round Launched',
          body: `${round.title} for ${startup.name} is now live in the investor marketplace.`,
          type: 'success',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
    return round;
  };

  const closeFundingRound = (roundId: string) => {
    const target = state.rounds.find((r) => r.id === roundId);
    if (!target || target.status !== 'open') return;
    const nowIso = new Date().toISOString();
    setState((prev) => ({
      ...prev,
      rounds: prev.rounds.map((r) =>
        r.id === roundId ? { ...r, status: 'closed' } : r,
      ),
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'Funding Round Closed',
          body: `${target.title} for ${target.startupName} has been closed to new investments.`,
          type: 'info',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
  };

  const submitInvestment = (input: InvestInput): InvestmentModel | null => {
    if (!currentUser) return null;
    const round = state.rounds.find((r) => r.id === input.roundId);
    if (!round) return null;
    const nowIso = new Date().toISOString();
    const isInstant = input.paymentMethod === 'stripe_card';
    const isSafepay = input.paymentMethod === 'safepay';
    const nextRaised = isInstant ? round.raisedAmount + input.amount : round.raisedAmount;
    const txHash = isInstant ? generateSepoliaTxHash(input.roundId) : undefined;
    const pct = isInstant ? calculateOwnershipPercent(input.amount, Math.max(nextRaised, 1)) : undefined;
    const bps = isInstant ? calculateOwnershipBasisPoints(input.amount, Math.max(nextRaised, 1)) : undefined;

    const inv: InvestmentModel = {
      id: input.trackerToken ? `sp_${input.trackerToken}` : `inv-${Date.now()}`,
      investorId: currentUser.uid,
      investorName: currentUser.displayName,
      startupId: round.startupId,
      startupName: round.startupName,
      roundId: round.id,
      roundTitle: round.title,
      amount: input.amount,
      status: isInstant ? 'confirmed' : 'pending',
      paymentMethod: input.paymentMethod,
      paymentRail: input.paymentRail ?? (isSafepay ? 'safepay' : 'manual'),
      trackerToken: input.trackerToken,
      paymentReference: input.paymentReference,
      paymentStatus: isInstant ? 'approved' : isSafepay ? 'awaiting_transfer' : 'under_review',
      escrowStatus: isInstant ? 'held' : 'pending',
      blockchainTxHash: txHash,
      ownershipPercent: pct,
      ownershipBasisPoints: bps,
      distributionStatus: 'pending',
      createdAt: nowIso,
    };

    setState((prev) => ({
      ...prev,
      investments: [inv, ...prev.investments],
      rounds: isInstant
        ? prev.rounds.map((r) =>
            r.id === round.id
              ? {
                  ...r,
                  raisedAmount: r.raisedAmount + input.amount,
                  investorCount: r.investorCount + 1,
                  status: r.raisedAmount + input.amount >= r.targetAmount ? 'funded' : r.status,
                }
              : r,
          )
        : prev.rounds,
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: isInstant
            ? 'Investment Confirmed & Recorded On-Chain'
            : isSafepay
              ? 'Safepay Checkout Initialized'
              : 'Escrow Payment Submitted',
          body: isInstant
            ? `Your $${input.amount.toLocaleString()} investment in ${round.startupName} is confirmed on Sepolia.`
            : isSafepay
              ? `Safepay session ${input.trackerToken ?? input.paymentReference} initialized for ${round.startupName}. Awaiting verified webhook confirmation.`
              : `Your $${input.amount.toLocaleString()} manual transfer (${input.paymentReference}) is pending admin verification.`,
          type: isInstant ? 'success' : 'info',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));

    return inv;
  };

  const reviewPaymentSubmission = (investmentId: string, approve: boolean) => {
    const inv = state.investments.find((i) => i.id === investmentId);
    if (!inv) return;
    const round = state.rounds.find((r) => r.id === inv.roundId);
    const nowIso = new Date().toISOString();

    if (!approve) {
      setState((prev) => ({
        ...prev,
        investments: prev.investments.map((i) =>
          i.id === investmentId
            ? { ...i, status: 'failed', paymentStatus: 'rejected', escrowStatus: 'refunded' }
            : i,
        ),
        notifications: [
          {
            id: `notif-${Date.now()}`,
            title: 'Payment Submission Rejected',
            body: `Manual transfer ${inv.paymentReference} for ${inv.startupName} was declined.`,
            type: 'warning',
            read: false,
            createdAt: nowIso,
          },
          ...prev.notifications,
        ],
      }));
      return;
    }

    const updatedRaised = (round?.raisedAmount ?? 0) + inv.amount;
    const txHash = generateSepoliaTxHash(inv.id);
    const pct = calculateOwnershipPercent(inv.amount, Math.max(updatedRaised, 1));
    const bps = calculateOwnershipBasisPoints(inv.amount, Math.max(updatedRaised, 1));

    setState((prev) => ({
      ...prev,
      investments: prev.investments.map((i) =>
        i.id === investmentId
          ? {
              ...i,
              status: 'confirmed',
              paymentStatus: 'approved',
              escrowStatus: 'held',
              blockchainTxHash: txHash,
              ownershipPercent: Number(pct.toFixed(2)),
              ownershipBasisPoints: bps,
            }
          : i,
      ),
      rounds: prev.rounds.map((r) =>
        r.id === inv.roundId
          ? {
              ...r,
              raisedAmount: r.raisedAmount + inv.amount,
              investorCount: r.investorCount + 1,
              status: r.raisedAmount + inv.amount >= r.targetAmount ? 'funded' : r.status,
            }
          : r,
      ),
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title: 'Payment Verified & Minted On-Chain',
          body: `${inv.investorName}'s $${inv.amount.toLocaleString()} investment in ${inv.startupName} was recorded on Sepolia.`,
          type: 'success',
          read: false,
          createdAt: nowIso,
        },
        ...prev.notifications,
      ],
    }));
  };

  const reviewUserVerification = (
    userId: string,
    approve: boolean,
    rejectionReason?: string,
  ) => {
    setState((prev) => ({
      ...prev,
      users: prev.users.map((u) =>
        u.uid === userId
          ? {
              ...u,
              isVerified: approve,
              verificationStatus: approve ? 'verified' : 'rejected',
              verificationRejectionReason: approve ? undefined : rejectionReason || 'Document illegible',
            }
          : u,
      ),
    }));
  };

  const initiateProfitDistribution = (roundId: string, profitPoolUsd: number) => {
    const round = state.rounds.find((r) => r.id === roundId);
    if (!round || profitPoolUsd <= 0) return false;
    const roundInvs = state.investments.filter((i) => i.roundId === roundId);
    const preview = calculateProfitDistribution(roundInvs, round.raisedAmount, profitPoolUsd);
    if (preview.allocations.length === 0) return false;

    const allocMap = new Map(preview.allocations.map((a) => [a.investmentId, a]));
    const nowIso = new Date().toISOString();
    const userMap = new Map(state.users.map((u) => [u.uid, u]));
    const investorNotifs: NotificationModel[] = preview.allocations.map((a, idx) => {
      const invUser = userMap.get(a.investorId);
      return {
        id: `notif-${Date.now()}-${idx}`,
        title: `Profit Available — ${round.startupName}`,
        body: `You earned $${a.profitAmountUsd.toLocaleString()} (${a.ownershipPercent.toFixed(2)}% stake).${invUser?.email ? ` Email sent to ${invUser.email}.` : ''} Add your account credentials to request withdrawal.`,
        type: 'success',
        read: false,
        recipientId: a.investorId,
        recipientEmail: invUser?.email,
        emailSent: Boolean(invUser?.email),
        startupId: round.startupId,
        investmentId: a.investmentId,
        createdAt: nowIso,
      };
    });

    setState((prev) => ({
      ...prev,
      investments: prev.investments.map((inv) => {
        const alloc = allocMap.get(inv.id);
        if (!alloc) return inv;
        return {
          ...inv,
          distributionStatus: 'profit_available',
          profitAmountUsd: alloc.profitAmountUsd,
          profitDeclaredAt: nowIso,
          profitAlertDismissed: false,
          ownershipPercent: Number(alloc.ownershipPercent.toFixed(2)),
          ownershipBasisPoints: alloc.ownershipBasisPoints,
        };
      }),
      rounds: prev.rounds.map((r) =>
        r.id === roundId
          ? {
              ...r,
              totalDistributedUsd: r.totalDistributedUsd + profitPoolUsd,
              distributionCount: r.distributionCount + 1,
              lastDistributionAt: nowIso,
            }
          : r,
      ),
      notifications: [...investorNotifs, ...prev.notifications],
    }));

    return true;
  };

  const releaseStartupProfits = (
    startupId: string,
    profitPoolUsd: number,
    roundId?: string,
  ): { ok: boolean; notifiedCount: number; emails: string[] } => {
    const startup = state.startups.find((s) => s.id === startupId);
    if (!startup || profitPoolUsd <= 0) {
      return { ok: false, notifiedCount: 0, emails: [] };
    }

    const matchingRounds = state.rounds.filter(
      (r) => r.startupId === startupId && (!roundId || r.id === roundId),
    );
    const totalRoundRaised = matchingRounds.reduce((sum, r) => sum + r.raisedAmount, 0);
    const candidateInvs = state.investments.filter(
      (i) => i.startupId === startupId && (!roundId || i.roundId === roundId),
    );

    const preview = calculateProfitDistribution(candidateInvs, totalRoundRaised, profitPoolUsd);
    if (preview.allocations.length === 0) {
      return { ok: false, notifiedCount: 0, emails: [] };
    }

    const allocMap = new Map(preview.allocations.map((a) => [a.investmentId, a]));
    const nowIso = new Date().toISOString();
    const userMap = new Map(state.users.map((u) => [u.uid, u]));
    const emails: string[] = [];

    const investorNotifs: NotificationModel[] = preview.allocations.map((a, idx) => {
      const invUser = userMap.get(a.investorId);
      if (invUser?.email && !emails.includes(invUser.email)) {
        emails.push(invUser.email);
      }
      return {
        id: `notif-${Date.now()}-${idx}`,
        title: `Profit Available — ${startup.name}`,
        body: `${startup.name} released profits! Your share is $${a.profitAmountUsd.toLocaleString()} (${a.ownershipPercent.toFixed(2)}% stake).${invUser?.email ? ` Notification email dispatched to ${invUser.email}.` : ''} Add your account credentials on your dashboard to request withdrawal.`,
        type: 'success',
        read: false,
        recipientId: a.investorId,
        recipientEmail: invUser?.email,
        emailSent: true,
        startupId: startup.id,
        investmentId: a.investmentId,
        createdAt: nowIso,
      };
    });

    const affectedRoundIds = new Set(
      candidateInvs.filter((i) => allocMap.has(i.id)).map((i) => i.roundId),
    );

    setState((prev) => ({
      ...prev,
      startups: prev.startups.map((s) =>
        s.id === startupId
          ? {
              ...s,
              availableProfitPoolUsd: 0,
              updatedAt: nowIso,
            }
          : s,
      ),
      investments: prev.investments.map((inv) => {
        const alloc = allocMap.get(inv.id);
        if (!alloc) return inv;
        return {
          ...inv,
          distributionStatus: 'profit_available',
          profitAmountUsd: alloc.profitAmountUsd,
          profitDeclaredAt: nowIso,
          profitAlertDismissed: false,
          ownershipPercent: Number(alloc.ownershipPercent.toFixed(2)),
          ownershipBasisPoints: alloc.ownershipBasisPoints,
        };
      }),
      rounds: prev.rounds.map((r) => {
        if (!affectedRoundIds.has(r.id)) return r;
        const roundShare = preview.allocations
          .filter((a) => candidateInvs.find((i) => i.id === a.investmentId)?.roundId === r.id)
          .reduce((sum, a) => sum + a.profitAmountUsd, 0);
        return {
          ...r,
          totalDistributedUsd: r.totalDistributedUsd + Math.round(roundShare * 100) / 100,
          distributionCount: r.distributionCount + 1,
          lastDistributionAt: nowIso,
        };
      }),
      notifications: [...investorNotifs, ...prev.notifications],
    }));

    return { ok: true, notifiedCount: preview.allocations.length, emails };
  };

  const submitProfitClaim = (
    investmentId: string,
    payoutDetails: { method: string; accountTitle: string; accountNumber: string; bankName?: string },
  ) => {
    const target = state.investments.find((i) => i.id === investmentId);
    const nowIso = new Date().toISOString();
    setState((prev) => ({
      ...prev,
      investments: prev.investments.map((inv) =>
        inv.id === investmentId
          ? {
              ...inv,
              distributionStatus: 'claim_requested',
              withdrawalRequestedAt: nowIso,
              profitAlertDismissed: true,
              investorPayoutDetails: payoutDetails,
            }
          : inv,
      ),
      notifications: target
        ? [
            {
              id: `notif-${Date.now()}-adm`,
              title: `Withdrawal Request — ${target.startupName}`,
              body: `${target.investorName} requested withdrawal of $${(target.profitAmountUsd ?? 0).toLocaleString()} via ${payoutDetails.method} (${payoutDetails.accountTitle}). Verify credentials and release profit.`,
              type: 'info',
              read: false,
              recipientRole: 'admin',
              startupId: target.startupId,
              investmentId: target.id,
              createdAt: nowIso,
            },
            ...prev.notifications,
          ]
        : prev.notifications,
    }));
  };

  const dismissProfitPopup = (investmentId: string) => {
    setState((prev) => ({
      ...prev,
      investments: prev.investments.map((inv) =>
        inv.id === investmentId ? { ...inv, profitAlertDismissed: true } : inv,
      ),
    }));
  };

  const completeProfitPayout = (investmentId: string, payoutReference: string) => {
    const target = state.investments.find((i) => i.id === investmentId);
    const invUser = target ? state.users.find((u) => u.uid === target.investorId) : undefined;
    const nowIso = new Date().toISOString();
    const txHash = generateSepoliaTxHash(`dist-${investmentId}`);
    setState((prev) => ({
      ...prev,
      investments: prev.investments.map((inv) =>
        inv.id === investmentId
          ? {
              ...inv,
              distributionStatus: 'released',
              distributionPayoutMethod: inv.investorPayoutDetails?.method ?? 'Bank Transfer',
              distributionPayoutReference: payoutReference,
              distributionTxHash: txHash,
              distributionRecordedAt: nowIso,
            }
          : inv,
      ),
      rounds: target
        ? prev.rounds.map((r) =>
            r.id === target.roundId ? { ...r, settlementStatus: 'released' } : r,
          )
        : prev.rounds,
      notifications: target
        ? [
            {
              id: `notif-${Date.now()}-rel`,
              title: `Profit Withdrawal Released — ${target.startupName}`,
              body: `Your withdrawal request of $${(target.profitAmountUsd ?? 0).toLocaleString()} has been verified and released (Ref: ${payoutReference}).${invUser?.email ? ` Confirmation email sent to ${invUser.email}.` : ''}`,
              type: 'success',
              read: false,
              recipientId: target.investorId,
              recipientEmail: invUser?.email,
              emailSent: Boolean(invUser?.email),
              startupId: target.startupId,
              investmentId: target.id,
              createdAt: nowIso,
            },
            ...prev.notifications,
          ]
        : prev.notifications,
    }));
  };

  const createSupportTicket = (subject: string, message: string) => {
    if (!currentUser) return;
    const ticket: SupportTicketModel = {
      id: `ticket-${Date.now()}`,
      userId: currentUser.uid,
      userName: currentUser.displayName,
      userEmail: currentUser.email,
      subject,
      message,
      status: 'open',
      createdAt: new Date().toISOString(),
    };
    setState((prev) => ({
      ...prev,
      tickets: [ticket, ...prev.tickets],
    }));
  };

  const respondToTicket = (ticketId: string, response: string) => {
    setState((prev) => ({
      ...prev,
      tickets: prev.tickets.map((t) =>
        t.id === ticketId ? { ...t, status: 'responded', adminResponse: response } : t,
      ),
    }));
  };

  const isNotifVisibleToCurrentUser = (n: NotificationModel) => {
    if (!currentUser) return false;
    if (!n.recipientId && !n.recipientRole) return true;
    if (n.recipientId && n.recipientId === currentUser.uid) return true;
    if (n.recipientRole && n.recipientRole === currentUser.role) return true;
    return false;
  };

  const visibleNotifications = state.notifications.filter(isNotifVisibleToCurrentUser);

  const markNotificationsRead = () => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) =>
        isNotifVisibleToCurrentUser(n) ? { ...n, read: true } : n,
      ),
    }));
  };

  const broadcastNotification = (title: string, body: string) => {
    setState((prev) => ({
      ...prev,
      notifications: [
        {
          id: `notif-${Date.now()}`,
          title,
          body,
          type: 'info',
          read: false,
          createdAt: new Date().toISOString(),
        },
        ...prev.notifications,
      ],
    }));
  };

  const resetDemoData = () => {
    localStorage.removeItem(STORAGE_KEY);
    setState({
      users: DEMO_USERS,
      currentUserId: currentUser?.uid ?? null,
      startups: DEMO_STARTUPS,
      rounds: DEMO_ROUNDS,
      investments: DEMO_INVESTMENTS,
      tickets: DEMO_TICKETS,
      notifications: DEMO_NOTIFICATIONS,
    });
  };

  const unreadNotificationsCount = visibleNotifications.filter((n) => !n.read).length;

  return (
    <AppContext.Provider
      value={{
        users: state.users,
        currentUser,
        startups: state.startups,
        rounds: state.rounds,
        investments: state.investments,
        tickets: state.tickets,
        notifications: visibleNotifications,
        unreadNotificationsCount,
        loginWithEmail,
        loginAsRole,
        loginWithGoogle,
        registerUser,
        verifyEmailCode,
        resendVerificationCode,
        logout,
        updateProfile,
        submitKycVerification,
        createStartup,
        moderateStartup,
        deleteStartup,
        createFundingRound,
        closeFundingRound,
        submitInvestment,
        reviewPaymentSubmission,
        reviewUserVerification,
        initiateProfitDistribution,
        releaseStartupProfits,
        submitProfitClaim,
        dismissProfitPopup,
        completeProfitPayout,
        createSupportTicket,
        respondToTicket,
        markNotificationsRead,
        broadcastNotification,
        resetDemoData,
      }}
    >
      {children}
    </AppContext.Provider>
  );
}

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
