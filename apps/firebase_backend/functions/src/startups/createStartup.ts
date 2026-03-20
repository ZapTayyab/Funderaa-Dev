import * as functions from "firebase-functions";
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

  // 4. Check for duplicate startup name by same founder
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

  // 5. Create startup document
  const startupId = uuidv4();

  await db.collection("startups").doc(startupId).set({
    id: startupId,
    founderId: uid,
    founderName,
    name: input.name,
    description: input.description,
    industry: input.industry,
    website: input.website ?? "",
    location: input.location ?? "",
    teamSize: input.teamSize,
    logoUrl: null,
    status: "pending",
    rejectionReason: null,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });

  functions.logger.info(`Startup ${startupId} created by ${uid}`);

  return success({ startupId }, "Startup submitted for review");
});
