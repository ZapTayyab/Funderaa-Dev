import * as functions from "firebase-functions/v1";
import { v4 as uuidv4 } from "uuid";
import {
  requireAuth,
  db,
  FieldValue,
  forbidden,
  success,
} from "../utils/helpers";
import { validate, createStartupSchema } from "../utils/validation";

export const createStartup = functions.https.onCall(async (data, context) => {
  // 1. Auth check
  const uid = requireAuth(context);

  // 2. Get user from Firestore — use as source of truth for role
  const userDoc = await db.collection("users").doc(uid).get();
  const userData = userDoc.data();
  const userRole = userData?.role as string | undefined;

  functions.logger.info(`createStartup called by ${uid} with role: ${userRole}`);

  if (userRole !== "entrepreneur") {
    forbidden(
      `Only founders can create startups. Your role is: ${userRole ?? "unknown"}`
    );
  }

  // 3. Validate input
  const input = validate(createStartupSchema, data);

  const founderName = userData?.displayName as string ?? "Unknown";

  // 4a. Check for duplicate startup name by same founder
  const existing = await db
    .collection("startups")
    .where("founderId", "==", uid)
    .where("name", "==", input.name)
    .limit(1)
    .get();

  if (!existing.empty) {
    throw new functions.https.HttpsError(
      "already-exists",
      "You already have a startup with this name"
    );
  }

  // 4b. Fraud Detection System
  const redFlags: string[] = [];

  // Check duplicate CNIC
  const existingCNIC = await db.collection("startups")
    .where("founderCNIC", "==", input.founderCNIC)
    .where("status", "!=", "rejected")
    .get();
  if (!existingCNIC.empty) {
    redFlags.push("CNIC_DUPLICATE");
  }

  // Check duplicate Phone
  const existingPhone = await db.collection("startups")
    .where("founderPhone", "==", input.founderPhone)
    .where("founderId", "!=", uid)
    .get();
  if (!existingPhone.empty) {
    redFlags.push("PHONE_DUPLICATE");
  }

  // Funding ask vs team size mismatch
  if ((input.targetAmount ?? 0) > 500000 && input.teamSize < 3) {
    redFlags.push("HIGH_ASK_SMALL_TEAM");
  }

  // Excessive equity
  if ((input.equityOffered ?? 0) > 40) {
    redFlags.push("EXCESSIVE_EQUITY");
  }

  // 5. Create startup document with unique FDR number
  const startupId = uuidv4();

  await db.runTransaction(async (transaction) => {
    const counterRef = db.collection("_counters").doc("startups");
    const counterDoc = await transaction.get(counterRef);
    
    let nextNumber = 1;
    if (counterDoc.exists) {
      nextNumber = (counterDoc.data()?.lastNumber ?? 0) + 1;
    }
    
    const formattedNumber = `FDR-${nextNumber.toString().padStart(6, "0")}`;

    transaction.set(counterRef, { lastNumber: nextNumber }, { merge: true });

    transaction.set(db.collection("startups").doc(startupId), {
      id: startupId,
      startupNumber: formattedNumber,
      founderId: uid,
      founderName,
      name: input.name,
      description: input.description,
      industry: input.industry,
      website: input.website ?? "",
      location: input.location ?? "",
      teamSize: input.teamSize,
      logoUrl: null,
      status: "submitted",
      rejectionReason: null,

      // Legal identity
      businessRegNumber: input.businessRegNumber ?? null,
      countryOfRegistration: input.countryOfRegistration ?? null,
      yearFounded: input.yearFounded ?? null,
      businessType: input.businessType ?? null,

      // Founder verification
      founderLegalName: input.founderLegalName,
      founderCNIC: input.founderCNIC,
      founderLinkedIn: input.founderLinkedIn,
      founderPhone: input.founderPhone,

      // Startup credibility
      currentStage: input.currentStage ?? null,
      monthlyRevenue: input.monthlyRevenue ?? null,
      customerCount: input.customerCount ?? null,
      previousFunding: input.previousFunding ?? null,
      teamFullTime: input.teamFullTime ?? null,
      teamPartTime: input.teamPartTime ?? null,

      // Financial
      targetAmount: input.targetAmount ?? null,
      equityOffered: input.equityOffered ?? null,
      useOfFunds: input.useOfFunds ?? null,
      projectedRevenue: input.projectedRevenue ?? null,
      burnRate: input.burnRate ?? null,

      // Documents (empty map initially)
      documents: {},
      documentsVerified: false,

      // Fraud detection
      riskFlags: redFlags,
      riskScore: redFlags.length,
      ipAddress: context.rawRequest?.ip ?? null,

      // Legal declarations
      declarationSignature: input.declarationSignature,
      declarationTimestamp: FieldValue.serverTimestamp(),
      declarationIpAddress: context.rawRequest?.ip ?? null,

      // Admin notes
      adminNotes: null,
      conditionalRequirements: [],
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  functions.logger.info(`Startup ${startupId} created by ${uid}`);

  return success({ startupId }, "Startup submitted for review");
});
