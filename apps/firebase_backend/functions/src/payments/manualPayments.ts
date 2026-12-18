import * as functions from "firebase-functions/v1";
import * as crypto from "crypto";
import { validate } from "../utils/validation";
import {
  COLLECTIONS,
  submitPaymentProofSchema,
  SubmitPaymentProofInput,
  reviewPaymentSubmissionSchema,
  ReviewPaymentSubmissionInput,
  initializeManualInvestmentSchema,
  InitializeManualInvestmentInput,
  throwPaymentError,
  computeMoneyBreakdown,
} from "./types";
import { db, FieldValue, forbidden, requireAuth, success } from "../utils/helpers";
import { runIdempotent } from "./idempotency";

async function requireAdmin(context: functions.https.CallableContext): Promise<string> {
  const uid = requireAuth(context);
  const claimRole = context.auth?.token?.role as string | undefined;
  if (claimRole === "admin") return uid;

  const userDoc = await db.collection(COLLECTIONS.users).doc(uid).get();
  const role = userDoc.data()?.role as string | undefined;
  if (role !== "admin") {
    forbidden("Admin access required.");
  }
  return uid;
}

/**
 * Function: initializeManualInvestment
 */
export const initializeManualInvestment = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const input = validate(initializeManualInvestmentSchema, data) as InitializeManualInvestmentInput;

  const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(input.roundId);
  const roundSnap = await roundRef.get();

  if (!roundSnap.exists) {
    throwPaymentError({ code: "round_not_found", message: "Round not found", httpCode: "not-found" });
  }

  const round = roundSnap.data()!;
  if (round.status !== "open") {
    throwPaymentError({ code: "round_not_open", message: "Round is not open" });
  }

  const userDoc = await db.collection(COLLECTIONS.users).doc(uid).get();
  const investorName = userDoc.data()?.displayName || "Investor";

  const startupSnap = await db.collection(COLLECTIONS.startups).doc(input.startupId).get();
  const isSpecialCategory = startupSnap.data()?.isSpecialCategory ?? false;

  const investmentId = db.collection(COLLECTIONS.investments).doc().id;
  const breakdown = computeMoneyBreakdown({ amount: input.amount, currency: "usd", isSpecialCategory });

  const investment = {
    id: investmentId,
    investorId: uid,
    investorName,
    startupId: input.startupId,
    startupName: round.startupName,
    startupLogoUrl: round.startupLogoUrl || null,
    roundId: input.roundId,
    roundTitle: round.title,
    amount: breakdown.principalAmount,
    currency: breakdown.currency,
    investorProcessingFeeAmount: breakdown.investorProcessingFeeAmount,
    platformSuccessFeeAmount: breakdown.platformSuccessFeeAmount,
    totalChargeAmount: breakdown.totalChargeAmount,
    paymentStatus: "awaiting_transfer",
    escrowStatus: "pending",
    status: "pending", // Legacy status
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  await db.collection(COLLECTIONS.investments).doc(investmentId).set(investment);

  return success({ investmentId });
});

/**
 * Function 1: submitPaymentProof (callable)
 */
export const submitPaymentProof = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const input = validate(submitPaymentProofSchema, data) as SubmitPaymentProofInput;

  const investmentRef = db.collection(COLLECTIONS.investments).doc(input.investmentId);
  const investmentSnap = await investmentRef.get();

  if (!investmentSnap.exists) {
    throwPaymentError({
      code: "investment_not_found",
      httpCode: "not-found",
      message: "Investment not found.",
    });
  }

  const investment = investmentSnap.data()!;
  if (investment.investorId !== uid) {
    forbidden("You can only submit payment for your own investments.");
  }

  if (investment.paymentStatus !== "awaiting_transfer") {
    throwPaymentError({
      code: "invalid_input",
      httpCode: "failed-precondition",
      message: `Cannot submit payment proof for investment with status: ${investment.paymentStatus}`,
    });
  }

  // Get credentials for calculation
  const configSnap = await db.collection(COLLECTIONS.config).doc("paymentCredentials").get();
  const config = configSnap.data();
  if (!config) {
    throwPaymentError({
      code: "invalid_input",
      httpCode: "failed-precondition",
      message: "Payment credentials config not found.",
    });
  }

  const submissionRef = db.collection(COLLECTIONS.paymentSubmissions).doc();
  const amountUsd = investment.amount;
  const exchangeRate = config.exchangeRate || 278;
  const feePercent = config.processingFeePercent || 2;
  const amountPKR = amountUsd * exchangeRate;
  const processingFeePKR = amountPKR * (feePercent / 100);
  const totalPKR = amountPKR + processingFeePKR;

  // Create short reference code FDR-XXXXXXXX
  const referenceCode = `FDR-${input.investmentId.substring(0, 8).toUpperCase()}`;

  const submission = {
    id: submissionRef.id,
    investmentId: input.investmentId,
    roundId: investment.roundId,
    startupId: investment.startupId,
    startupName: investment.startupName,
    investorId: uid,
    investorName: investment.investorName || "Investor",
    amountUsd,
    amountPKR,
    processingFeePKR,
    totalPKR,
    referenceCode,
    paymentMethod: input.paymentMethod,
    transactionId: input.transactionId,
    receiptBase64: input.receiptBase64,
    additionalNotes: input.additionalNotes || "",
    status: "pending",
    adminId: null,
    adminNote: null,
    reviewedAt: null,
    blockchainTxHash: null,
    blockchainEventId: null,
    submittedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  await db.runTransaction(async (tx) => {
    tx.set(submissionRef, submission);
    tx.set(
      investmentRef,
      {
        paymentStatus: "under_review",
        paymentSubmissionId: submissionRef.id,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  });

  // Trigger admin notification
  await db.collection(COLLECTIONS.notifications).add({
    userId: "admin_broadcast", // Special ID for all admins or handle via dashboard query
    type: "new_submission",
    title: "New Payment Submission",
    body: `New ${input.paymentMethod} proof submitted by ${submission.investorName} for FDR-${input.investmentId.substring(0, 8).toUpperCase()}`,
    data: { submissionId: submissionRef.id, investmentId: input.investmentId },
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });

  return success({ submissionId: submissionRef.id });
});

/**
 * Function 2: reviewPaymentSubmission (callable)
 */
export const reviewPaymentSubmission = functions.https.onCall(async (data, context) => {
  const adminId = await requireAdmin(context);
  const input = validate(reviewPaymentSubmissionSchema, data) as ReviewPaymentSubmissionInput;

  const submissionRef = db.collection(COLLECTIONS.paymentSubmissions).doc(input.submissionId);

  return runIdempotent({
    key: `reviewSubmission:${input.submissionId}`,
    meta: { submissionId: input.submissionId, action: input.action },
    handler: async () => {
      const submissionSnap = await submissionRef.get();
      if (!submissionSnap.exists) {
        throwPaymentError({
          code: "invalid_input",
          httpCode: "not-found",
          message: "Submission not found.",
        });
      }

      const submission = submissionSnap.data()!;

      const desiredStatus = input.action === "approve" ? "approved" : "rejected";
      if (submission.status === desiredStatus) {
        // A previous invocation already committed this decision but may have
        // failed to persist idempotency state. Treat the retry as success.
        return success({ status: input.action });
      }
      if (submission.status !== "pending") {
        throwPaymentError({
          code: "already_committed",
          httpCode: "failed-precondition",
          message: `Submission already reviewed. Status: ${submission.status}`,
        });
      }

      const investmentId = submission.investmentId;
      const investmentRef = db.collection(COLLECTIONS.investments).doc(investmentId);
      const roundId = submission.roundId as string | undefined;
      const roundRef = roundId
        ? db.collection(COLLECTIONS.fundingRounds).doc(roundId)
        : null;
      const amountUsd =
        typeof submission.amountUsd === "number" ? submission.amountUsd : 0;

      if (input.action === "approve") {
        // Duplicate check for transactionId
        const dupSnap = await db.collection(COLLECTIONS.paymentSubmissions)
          .where("transactionId", "==", submission.transactionId)
          .where("status", "==", "approved")
          .get();

        if (!dupSnap.empty) {
          throwPaymentError({
            code: "already_exists",
            httpCode: "already-exists",
            message: "This transaction ID has already been approved for another submission.",
          });
        }

        await db.runTransaction(async (tx) => {
          // 1. Reads (all reads happen before writes)
          const roundSnap = roundRef ? await tx.get(roundRef) : null;

          // 2. Logic & Writes
          const mockTxHash = "0x" + crypto.createHash("sha256").update(input.submissionId).digest("hex");
          tx.set(
            submissionRef,
            {
              status: "approved",
              adminId,
              adminNote: input.adminNote || "Payment verified.",
              blockchainTxHash: mockTxHash,
              reviewedAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          tx.set(
            investmentRef,
            {
              id: investmentId,
              investorId: submission.investorId,
              investorName: submission.investorName,
              startupId: submission.startupId,
              startupName: submission.startupName,
              roundId: submission.roundId,
              amount: submission.amountUsd,
              currency: "usd",
              status: "approved",
              paymentStatus: "approved",
              escrowStatus: "held",
              createdAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          // Update round aggregations
          if (roundRef && roundSnap && roundSnap.exists) {
            tx.update(roundRef, {
              raisedAmount: FieldValue.increment(amountUsd),
              investorCount: FieldValue.increment(1),
              updatedAt: FieldValue.serverTimestamp(),
            });
          }
        });

        // Check if round target reached
        if (roundRef && amountUsd > 0) {
          const updatedRoundSnap = await roundRef.get();
          if (updatedRoundSnap.exists) {
            const roundData = updatedRoundSnap.data()!;
            if (roundData.raisedAmount >= roundData.targetAmount) {
              await roundRef.update({ status: "closed" });
            }
          }
        }

        // Blockchain event
        const blockchainEventRef = db.collection(COLLECTIONS.blockchainEvents).doc();
        await blockchainEventRef.set({
          eventName: "PaymentVerified",
          investmentId,
          submissionId: input.submissionId,
          transactionId: submission.transactionId,
          paymentMethod: submission.paymentMethod,
          amountPKR: submission.amountPKR,
          amountUsd: submission.amountUsd,
          adminId,
          idempotencyKey: `PaymentVerified:${input.submissionId}`,
          createdAt: FieldValue.serverTimestamp(),
        });

        // Notify investor
        await db.collection(COLLECTIONS.notifications).add({
          userId: submission.investorId,
          type: "payment_approved",
          title: "Payment Verified",
          body: `Your payment of PKR ${submission.totalPKR} for FDR-${investmentId.substring(0, 8).toUpperCase()} has been verified.`,
          data: { investmentId, submissionId: input.submissionId },
          read: false,
          createdAt: FieldValue.serverTimestamp(),
        });

      } else {
        // Reject
        await db.runTransaction(async (tx) => {
          tx.set(
            submissionRef,
            {
              status: "rejected",
              adminId,
              adminNote: input.adminNote || null,
              reviewedAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          tx.set(
            investmentRef,
            {
              id: investmentId,
              investorId: submission.investorId,
              investorName: submission.investorName,
              startupId: submission.startupId,
              startupName: submission.startupName,
              roundId: submission.roundId,
              amount: submission.amountUsd,
              currency: "usd",
              status: "rejected",
              paymentStatus: "rejected",
              escrowStatus: "refunded",
              createdAt: FieldValue.serverTimestamp(),
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        });

        // Notify investor
        await db.collection(COLLECTIONS.notifications).add({
          userId: submission.investorId,
          type: "payment_rejected",
          title: "Payment Rejected",
          body: `Your payment submission for FDR-${investmentId.substring(0, 8).toUpperCase()} was rejected. Reason: ${input.adminNote || "No reason provided."}`,
          data: { investmentId, submissionId: input.submissionId },
          read: false,
          createdAt: FieldValue.serverTimestamp(),
        });
      }

      return success({ status: input.action });
    },
  });
});

/**
 * Function 3: releaseFundsToStartup (callable)
 */
export const releaseFundsToStartup = functions.https.onCall(async (data, context) => {
  const adminId = await requireAdmin(context);
  const { roundId } = data;

  if (!roundId) {
    throwPaymentError({ code: "invalid_input", message: "Missing roundId", httpCode: "invalid-argument" });
  }

  const key = `releaseFundsManual:${roundId}`;

  return runIdempotent({
    key,
    meta: { roundId },
    handler: async () => {
      const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(roundId);
      const roundSnap = await roundRef.get();
      if (!roundSnap.exists) {
        throwPaymentError({ code: "round_not_found", message: "Round not found", httpCode: "not-found" });
      }

      const round = roundSnap.data()!;
      if (round.status !== "closed") {
        throwPaymentError({ code: "round_not_open", message: "Round is not closed yet.", httpCode: "failed-precondition" });
      }

      // Validate all investments in round have escrowStatus 'held'
      const investmentsSnap = await db.collection(COLLECTIONS.investments)
        .where("roundId", "==", roundId)
        .where("paymentStatus", "==", "approved")
        .get();

      const unheld = investmentsSnap.docs.filter(d => d.data().escrowStatus !== "held");
      if (unheld.length > 0) {
        throwPaymentError({
          code: "not_ready_to_settle",
          message: "Some investments are not in 'held' state.",
          httpCode: "failed-precondition"
        });
      }

      const totalAmountUsd = investmentsSnap.docs.reduce((acc, doc) => acc + (doc.data().amount || 0), 0);
      const totalAmountPKR = totalAmountUsd * (round.exchangeRate || 278); // Using round's rate or default

      await db.runTransaction(async (tx) => {
        for (const doc of investmentsSnap.docs) {
          tx.set(
            doc.ref,
            {
              escrowStatus: "released",
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        }

        tx.update(roundRef, {
          settlementStatus: "released",
          fundsReleasedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });

        // Blockchain event
        const eventRef = db.collection(COLLECTIONS.blockchainEvents).doc();
        tx.set(eventRef, {
          eventName: "FundsReleased",
          roundId,
          startupId: round.startupId,
          totalAmountUsd,
          totalAmountPKR,
          investmentCount: investmentsSnap.size,
          adminId,
          releasedAt: FieldValue.serverTimestamp(),
          idempotencyKey: `FundsReleased:${roundId}`,
          createdAt: FieldValue.serverTimestamp(),
        });
      });

      // Log admin action
      await db.collection("adminActionLogs").add({
        adminId,
        action: "RELEASE_FUNDS",
        targetId: roundId,
        details: { totalAmountUsd, investmentCount: investmentsSnap.size },
        timestamp: FieldValue.serverTimestamp(),
      });

      return success({ released: totalAmountUsd });
    }
  });
});

/**
 * Function 4: getPaymentCredentials (callable)
 */
export const getPaymentCredentials = functions.https.onCall(async (data, context) => {
  requireAuth(context);

  const configRef = db.collection(COLLECTIONS.config).doc("paymentCredentials");
  const configSnap = await configRef.get();

  if (!configSnap.exists) {
    // Return default empty if not setup
    return {
      bank: { bankName: 'HBL', accountTitle: 'Funderaa Escrow Account', accountNumber: 'XXXX-XXXX-XXXX', iban: 'PKXXHBXX0000000000000', isEnabled: true },
      ubl: { bankName: 'UBL', accountTitle: 'Funderaa Escrow Account', accountNumber: 'XXXX-XXXX-XXXX', iban: 'PKXXUBLX0000000000000', isEnabled: true },
      easypaisa: { accountTitle: 'Funderaa', mobileNumber: '03XX-XXXXXXX', isEnabled: true },
      jazzcash: { accountTitle: 'Funderaa', mobileNumber: '03XX-XXXXXXX', isEnabled: true },
      exchangeRate: 278,
      processingFeePercent: 2,
    };
  }

  return configSnap.data();
});

export const updatePaymentCredentials = functions.https.onCall(async (data, context) => {
  await requireAdmin(context);

  const configRef = db.collection(COLLECTIONS.config).doc("paymentCredentials");
  await configRef.set({
    ...data,
    updatedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  return success({}, "Payment credentials updated successfully");
});

/**
 * Function: saveBlockchainTxHash (callable)
 * Called by the admin client after recording on the blockchain.
 * Uses Admin SDK to bypass Firestore security rules.
 */
export const saveBlockchainTxHash = functions.https.onCall(async (data, context) => {
  await requireAdmin(context);

  const { submissionId, txHash } = data;
  if (!submissionId || !txHash) {
    throwPaymentError({
      code: "invalid_input",
      message: "Missing submissionId or txHash",
      httpCode: "invalid-argument",
    });
  }

  const submissionRef = db.collection(COLLECTIONS.paymentSubmissions).doc(submissionId);
  const submissionSnap = await submissionRef.get();
  if (!submissionSnap.exists) {
    throwPaymentError({
      code: "invalid_input",
      message: "Submission not found",
      httpCode: "not-found",
    });
  }

  const submission = submissionSnap.data()!;
  const investmentId = submission.investmentId;
  const investmentRef = db.collection(COLLECTIONS.investments).doc(investmentId);

  await Promise.all([
    submissionRef.update({
      blockchainTxHash: txHash,
      updatedAt: FieldValue.serverTimestamp(),
    }),
    investmentRef.set(
      {
        blockchainTxHash: txHash,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    ),
  ]);

  return success({ submissionId, txHash });
});
