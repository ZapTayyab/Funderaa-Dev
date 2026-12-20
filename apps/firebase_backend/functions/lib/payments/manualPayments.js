"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.saveBlockchainTxHash = exports.updatePaymentCredentials = exports.getPaymentCredentials = exports.releaseFundsToStartup = exports.reviewPaymentSubmission = exports.submitPaymentProof = exports.initializeManualInvestment = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const crypto = __importStar(require("crypto"));
const validation_1 = require("../utils/validation");
const types_1 = require("./types");
const helpers_1 = require("../utils/helpers");
const idempotency_1 = require("./idempotency");
async function requireAdmin(context) {
    var _a, _b, _c;
    const uid = (0, helpers_1.requireAuth)(context);
    const claimRole = (_b = (_a = context.auth) === null || _a === void 0 ? void 0 : _a.token) === null || _b === void 0 ? void 0 : _b.role;
    if (claimRole === "admin")
        return uid;
    const userDoc = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid).get();
    const role = (_c = userDoc.data()) === null || _c === void 0 ? void 0 : _c.role;
    if (role !== "admin") {
        (0, helpers_1.forbidden)("Admin access required.");
    }
    return uid;
}
/**
 * Function: initializeManualInvestment
 */
exports.initializeManualInvestment = functions.https.onCall(async (data, context) => {
    var _a, _b, _c;
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(types_1.initializeManualInvestmentSchema, data);
    const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(input.roundId);
    const roundSnap = await roundRef.get();
    if (!roundSnap.exists) {
        (0, types_1.throwPaymentError)({ code: "round_not_found", message: "Round not found", httpCode: "not-found" });
    }
    const round = roundSnap.data();
    if (round.status !== "open") {
        (0, types_1.throwPaymentError)({ code: "round_not_open", message: "Round is not open" });
    }
    const userDoc = await helpers_1.db.collection(types_1.COLLECTIONS.users).doc(uid).get();
    const investorName = ((_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.displayName) || "Investor";
    const startupSnap = await helpers_1.db.collection(types_1.COLLECTIONS.startups).doc(input.startupId).get();
    const isSpecialCategory = (_c = (_b = startupSnap.data()) === null || _b === void 0 ? void 0 : _b.isSpecialCategory) !== null && _c !== void 0 ? _c : false;
    const investmentId = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc().id;
    const breakdown = (0, types_1.computeMoneyBreakdown)({ amount: input.amount, currency: "usd", isSpecialCategory });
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
        createdAt: helpers_1.FieldValue.serverTimestamp(),
        updatedAt: helpers_1.FieldValue.serverTimestamp(),
    };
    await helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId).set(investment);
    return (0, helpers_1.success)({ investmentId });
});
/**
 * Function 1: submitPaymentProof (callable)
 */
exports.submitPaymentProof = functions.https.onCall(async (data, context) => {
    const uid = (0, helpers_1.requireAuth)(context);
    const input = (0, validation_1.validate)(types_1.submitPaymentProofSchema, data);
    const investmentRef = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(input.investmentId);
    const investmentSnap = await investmentRef.get();
    if (!investmentSnap.exists) {
        (0, types_1.throwPaymentError)({
            code: "investment_not_found",
            httpCode: "not-found",
            message: "Investment not found.",
        });
    }
    const investment = investmentSnap.data();
    if (investment.investorId !== uid) {
        (0, helpers_1.forbidden)("You can only submit payment for your own investments.");
    }
    if (investment.paymentStatus !== "awaiting_transfer") {
        (0, types_1.throwPaymentError)({
            code: "invalid_input",
            httpCode: "failed-precondition",
            message: `Cannot submit payment proof for investment with status: ${investment.paymentStatus}`,
        });
    }
    // Get credentials for calculation
    const configSnap = await helpers_1.db.collection(types_1.COLLECTIONS.config).doc("paymentCredentials").get();
    const config = configSnap.data();
    if (!config) {
        (0, types_1.throwPaymentError)({
            code: "invalid_input",
            httpCode: "failed-precondition",
            message: "Payment credentials config not found.",
        });
    }
    const submissionRef = helpers_1.db.collection(types_1.COLLECTIONS.paymentSubmissions).doc();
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
        submittedAt: helpers_1.FieldValue.serverTimestamp(),
        updatedAt: helpers_1.FieldValue.serverTimestamp(),
    };
    await helpers_1.db.runTransaction(async (tx) => {
        tx.set(submissionRef, submission);
        tx.set(investmentRef, {
            paymentStatus: "under_review",
            paymentSubmissionId: submissionRef.id,
            updatedAt: helpers_1.FieldValue.serverTimestamp(),
        }, { merge: true });
    });
    // Trigger admin notification
    await helpers_1.db.collection(types_1.COLLECTIONS.notifications).add({
        userId: "admin_broadcast", // Special ID for all admins or handle via dashboard query
        type: "new_submission",
        title: "New Payment Submission",
        body: `New ${input.paymentMethod} proof submitted by ${submission.investorName} for FDR-${input.investmentId.substring(0, 8).toUpperCase()}`,
        data: { submissionId: submissionRef.id, investmentId: input.investmentId },
        read: false,
        createdAt: helpers_1.FieldValue.serverTimestamp(),
    });
    return (0, helpers_1.success)({ submissionId: submissionRef.id });
});
/**
 * Function 2: reviewPaymentSubmission (callable)
 */
exports.reviewPaymentSubmission = functions.https.onCall(async (data, context) => {
    const adminId = await requireAdmin(context);
    const input = (0, validation_1.validate)(types_1.reviewPaymentSubmissionSchema, data);
    const submissionRef = helpers_1.db.collection(types_1.COLLECTIONS.paymentSubmissions).doc(input.submissionId);
    return (0, idempotency_1.runIdempotent)({
        key: `reviewSubmission:${input.submissionId}`,
        meta: { submissionId: input.submissionId, action: input.action },
        handler: async () => {
            const submissionSnap = await submissionRef.get();
            if (!submissionSnap.exists) {
                (0, types_1.throwPaymentError)({
                    code: "invalid_input",
                    httpCode: "not-found",
                    message: "Submission not found.",
                });
            }
            const submission = submissionSnap.data();
            const desiredStatus = input.action === "approve" ? "approved" : "rejected";
            if (submission.status === desiredStatus) {
                // A previous invocation already committed this decision but may have
                // failed to persist idempotency state. Treat the retry as success.
                return (0, helpers_1.success)({ status: input.action });
            }
            if (submission.status !== "pending") {
                (0, types_1.throwPaymentError)({
                    code: "already_committed",
                    httpCode: "failed-precondition",
                    message: `Submission already reviewed. Status: ${submission.status}`,
                });
            }
            const investmentId = submission.investmentId;
            const investmentRef = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId);
            const roundId = submission.roundId;
            const roundRef = roundId
                ? helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(roundId)
                : null;
            const amountUsd = typeof submission.amountUsd === "number" ? submission.amountUsd : 0;
            if (input.action === "approve") {
                // Duplicate check for transactionId
                const dupSnap = await helpers_1.db.collection(types_1.COLLECTIONS.paymentSubmissions)
                    .where("transactionId", "==", submission.transactionId)
                    .where("status", "==", "approved")
                    .get();
                if (!dupSnap.empty) {
                    (0, types_1.throwPaymentError)({
                        code: "already_exists",
                        httpCode: "already-exists",
                        message: "This transaction ID has already been approved for another submission.",
                    });
                }
                await helpers_1.db.runTransaction(async (tx) => {
                    // 1. Reads (all reads happen before writes)
                    const roundSnap = roundRef ? await tx.get(roundRef) : null;
                    // 2. Logic & Writes
                    const mockTxHash = "0x" + crypto.createHash("sha256").update(input.submissionId).digest("hex");
                    tx.set(submissionRef, {
                        status: "approved",
                        adminId,
                        adminNote: input.adminNote || "Payment verified.",
                        blockchainTxHash: mockTxHash,
                        reviewedAt: helpers_1.FieldValue.serverTimestamp(),
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                    tx.set(investmentRef, {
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
                        createdAt: helpers_1.FieldValue.serverTimestamp(),
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                    // Update round aggregations
                    if (roundRef && roundSnap && roundSnap.exists) {
                        tx.update(roundRef, {
                            raisedAmount: helpers_1.FieldValue.increment(amountUsd),
                            investorCount: helpers_1.FieldValue.increment(1),
                            updatedAt: helpers_1.FieldValue.serverTimestamp(),
                        });
                    }
                });
                // Check if round target reached
                if (roundRef && amountUsd > 0) {
                    const updatedRoundSnap = await roundRef.get();
                    if (updatedRoundSnap.exists) {
                        const roundData = updatedRoundSnap.data();
                        if (roundData.raisedAmount >= roundData.targetAmount) {
                            await roundRef.update({ status: "closed" });
                        }
                    }
                }
                // Blockchain event
                const blockchainEventRef = helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).doc();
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
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                });
                // Notify investor
                await helpers_1.db.collection(types_1.COLLECTIONS.notifications).add({
                    userId: submission.investorId,
                    type: "payment_approved",
                    title: "Payment Verified",
                    body: `Your payment of PKR ${submission.totalPKR} for FDR-${investmentId.substring(0, 8).toUpperCase()} has been verified.`,
                    data: { investmentId, submissionId: input.submissionId },
                    read: false,
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                });
            }
            else {
                // Reject
                await helpers_1.db.runTransaction(async (tx) => {
                    tx.set(submissionRef, {
                        status: "rejected",
                        adminId,
                        adminNote: input.adminNote || null,
                        reviewedAt: helpers_1.FieldValue.serverTimestamp(),
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                    tx.set(investmentRef, {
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
                        createdAt: helpers_1.FieldValue.serverTimestamp(),
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                });
                // Notify investor
                await helpers_1.db.collection(types_1.COLLECTIONS.notifications).add({
                    userId: submission.investorId,
                    type: "payment_rejected",
                    title: "Payment Rejected",
                    body: `Your payment submission for FDR-${investmentId.substring(0, 8).toUpperCase()} was rejected. Reason: ${input.adminNote || "No reason provided."}`,
                    data: { investmentId, submissionId: input.submissionId },
                    read: false,
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                });
            }
            return (0, helpers_1.success)({ status: input.action });
        },
    });
});
/**
 * Function 3: releaseFundsToStartup (callable)
 */
exports.releaseFundsToStartup = functions.https.onCall(async (data, context) => {
    const adminId = await requireAdmin(context);
    const { roundId } = data;
    if (!roundId) {
        (0, types_1.throwPaymentError)({ code: "invalid_input", message: "Missing roundId", httpCode: "invalid-argument" });
    }
    const key = `releaseFundsManual:${roundId}`;
    return (0, idempotency_1.runIdempotent)({
        key,
        meta: { roundId },
        handler: async () => {
            const roundRef = helpers_1.db.collection(types_1.COLLECTIONS.fundingRounds).doc(roundId);
            const roundSnap = await roundRef.get();
            if (!roundSnap.exists) {
                (0, types_1.throwPaymentError)({ code: "round_not_found", message: "Round not found", httpCode: "not-found" });
            }
            const round = roundSnap.data();
            if (round.status !== "closed") {
                (0, types_1.throwPaymentError)({ code: "round_not_open", message: "Round is not closed yet.", httpCode: "failed-precondition" });
            }
            // Validate all investments in round have escrowStatus 'held'
            const investmentsSnap = await helpers_1.db.collection(types_1.COLLECTIONS.investments)
                .where("roundId", "==", roundId)
                .where("paymentStatus", "==", "approved")
                .get();
            const unheld = investmentsSnap.docs.filter(d => d.data().escrowStatus !== "held");
            if (unheld.length > 0) {
                (0, types_1.throwPaymentError)({
                    code: "not_ready_to_settle",
                    message: "Some investments are not in 'held' state.",
                    httpCode: "failed-precondition"
                });
            }
            const totalAmountUsd = investmentsSnap.docs.reduce((acc, doc) => acc + (doc.data().amount || 0), 0);
            const totalAmountPKR = totalAmountUsd * (round.exchangeRate || 278); // Using round's rate or default
            await helpers_1.db.runTransaction(async (tx) => {
                for (const doc of investmentsSnap.docs) {
                    tx.set(doc.ref, {
                        escrowStatus: "released",
                        updatedAt: helpers_1.FieldValue.serverTimestamp(),
                    }, { merge: true });
                }
                tx.update(roundRef, {
                    settlementStatus: "released",
                    fundsReleasedAt: helpers_1.FieldValue.serverTimestamp(),
                    updatedAt: helpers_1.FieldValue.serverTimestamp(),
                });
                // Blockchain event
                const eventRef = helpers_1.db.collection(types_1.COLLECTIONS.blockchainEvents).doc();
                tx.set(eventRef, {
                    eventName: "FundsReleased",
                    roundId,
                    startupId: round.startupId,
                    totalAmountUsd,
                    totalAmountPKR,
                    investmentCount: investmentsSnap.size,
                    adminId,
                    releasedAt: helpers_1.FieldValue.serverTimestamp(),
                    idempotencyKey: `FundsReleased:${roundId}`,
                    createdAt: helpers_1.FieldValue.serverTimestamp(),
                });
            });
            // Log admin action
            await helpers_1.db.collection("adminActionLogs").add({
                adminId,
                action: "RELEASE_FUNDS",
                targetId: roundId,
                details: { totalAmountUsd, investmentCount: investmentsSnap.size },
                timestamp: helpers_1.FieldValue.serverTimestamp(),
            });
            return (0, helpers_1.success)({ released: totalAmountUsd });
        }
    });
});
/**
 * Function 4: getPaymentCredentials (callable)
 */
exports.getPaymentCredentials = functions.https.onCall(async (data, context) => {
    (0, helpers_1.requireAuth)(context);
    const configRef = helpers_1.db.collection(types_1.COLLECTIONS.config).doc("paymentCredentials");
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
exports.updatePaymentCredentials = functions.https.onCall(async (data, context) => {
    await requireAdmin(context);
    const configRef = helpers_1.db.collection(types_1.COLLECTIONS.config).doc("paymentCredentials");
    await configRef.set(Object.assign(Object.assign({}, data), { updatedAt: helpers_1.FieldValue.serverTimestamp() }), { merge: true });
    return (0, helpers_1.success)({}, "Payment credentials updated successfully");
});
/**
 * Function: saveBlockchainTxHash (callable)
 * Called by the admin client after recording on the blockchain.
 * Uses Admin SDK to bypass Firestore security rules.
 */
exports.saveBlockchainTxHash = functions.https.onCall(async (data, context) => {
    await requireAdmin(context);
    const { submissionId, txHash } = data;
    if (!submissionId || !txHash) {
        (0, types_1.throwPaymentError)({
            code: "invalid_input",
            message: "Missing submissionId or txHash",
            httpCode: "invalid-argument",
        });
    }
    const submissionRef = helpers_1.db.collection(types_1.COLLECTIONS.paymentSubmissions).doc(submissionId);
    const submissionSnap = await submissionRef.get();
    if (!submissionSnap.exists) {
        (0, types_1.throwPaymentError)({
            code: "invalid_input",
            message: "Submission not found",
            httpCode: "not-found",
        });
    }
    const submission = submissionSnap.data();
    const investmentId = submission.investmentId;
    const investmentRef = helpers_1.db.collection(types_1.COLLECTIONS.investments).doc(investmentId);
    await Promise.all([
        submissionRef.update({
            blockchainTxHash: txHash,
            updatedAt: helpers_1.FieldValue.serverTimestamp(),
        }),
        investmentRef.set({
            blockchainTxHash: txHash,
            updatedAt: helpers_1.FieldValue.serverTimestamp(),
        }, { merge: true }),
    ]);
    return (0, helpers_1.success)({ submissionId, txHash });
});
//# sourceMappingURL=manualPayments.js.map