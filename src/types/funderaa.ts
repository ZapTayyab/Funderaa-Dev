export type UserRole = 'investor' | 'entrepreneur' | 'admin';

export type VerificationStatus = 'unverified' | 'pending' | 'verified' | 'rejected';

export type StartupStatus =
  | 'pending'
  | 'approved'
  | 'rejected'
  | 'changes_requested'
  | 'suspended'
  | 'archived';

export type RoundStatus = 'open' | 'closed' | 'funded';

export type InvestmentStatus = 'pending' | 'in_escrow' | 'confirmed' | 'failed' | 'refunded';

export type PaymentStatus = 'awaiting_transfer' | 'under_review' | 'approved' | 'rejected' | 'released';

export type DistributionStatus =
  | 'pending'
  | 'profit_available'
  | 'claim_requested'
  | 'distributed'
  | 'released'
  | 'recorded_on_chain';

export interface UserModel {
  uid: string;
  email: string;
  displayName: string;
  role: UserRole;
  isVerified: boolean;
  verificationStatus: VerificationStatus;
  verificationIdType?: string;
  verificationIdFrontName?: string;
  verificationIdBackName?: string;
  verificationSelfieName?: string;
  verificationRejectionReason?: string;
  verificationSubmittedAt?: string;
  verificationAttempts: number;
  walletAddress?: string;
  password?: string;
  emailVerified?: boolean;
  emailVerificationCode?: string;
  emailVerificationSentAt?: string;
  createdAt: string;
}

export interface StartupModel {
  id: string;
  startupNumber: string; // e.g., FDR-104201
  founderId: string;
  founderName: string;
  name: string;
  description: string;
  industry: string;
  website?: string;
  bannerUrl?: string;
  location: string;
  teamSize: number;
  status: StartupStatus;
  rejectionReason?: string;
  adminNotes?: string;
  businessRegNumber?: string;
  countryOfRegistration?: string;
  yearFounded?: number;
  businessType?: string;
  currentStage: string;
  monthlyRevenue?: string;
  customerCount?: number;
  targetAmount: number;
  equityOffered: number;
  valuation: number;
  availableProfitPoolUsd?: number;
  useOfFunds?: Record<string, number>;
  riskScore: number;
  riskFlags: string[];
  documentsVerified: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface FundingRoundModel {
  id: string;
  startupId: string;
  startupName: string;
  founderId: string;
  title: string;
  targetAmount: number;
  raisedAmount: number;
  minInvestment: number;
  status: RoundStatus;
  deadline: string;
  investorCount: number;
  valuation: number;
  equityOffered?: number;
  settlementStatus: 'unreleased' | 'releasing' | 'released';
  totalDistributedUsd: number;
  distributionCount: number;
  lastDistributionAt?: string;
  createdAt: string;
}

export interface InvestmentModel {
  id: string;
  investorId: string;
  investorName: string;
  startupId: string;
  startupName: string;
  roundId: string;
  roundTitle: string;
  amount: number;
  status: InvestmentStatus;
  paymentMethod: 'manual_bank' | 'easypaisa' | 'stripe_card' | 'safepay';
  paymentRail?: 'safepay' | 'manual';
  trackerToken?: string;
  verifiedAt?: string;
  paymentReference: string;
  paymentStatus: PaymentStatus;
  escrowStatus: 'pending' | 'held' | 'released' | 'refunded';
  blockchainTxHash?: string;
  ownershipPercent?: number;
  ownershipBasisPoints?: number;
  distributionStatus?: DistributionStatus;
  profitAmountUsd?: number;
  profitDeclaredAt?: string;
  profitAlertDismissed?: boolean;
  withdrawalRequestedAt?: string;
  distributionTxHash?: string;
  distributionPayoutMethod?: string;
  distributionPayoutReference?: string;
  distributionRecordedAt?: string;
  investorPayoutDetails?: {
    method: string;
    accountTitle: string;
    accountNumber: string;
    bankName?: string;
  };
  createdAt: string;
}

export interface SupportTicketModel {
  id: string;
  userId: string;
  userName: string;
  userEmail: string;
  subject: string;
  message: string;
  status: 'open' | 'responded';
  adminResponse?: string;
  createdAt: string;
}

export interface NotificationModel {
  id: string;
  title: string;
  body: string;
  type: 'info' | 'success' | 'warning';
  read: boolean;
  recipientId?: string;
  recipientRole?: UserRole;
  recipientEmail?: string;
  emailSent?: boolean;
  startupId?: string;
  investmentId?: string;
  createdAt: string;
}
