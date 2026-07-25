import * as functions from "firebase-functions/v1";
import { db, success, forbidden } from "../utils/helpers";

/**
 * Retroactively assigns unique FDR numbers to startups currently missing one 
 * or having the default FDR-000000.
 */
export const assignStartupNumber = functions.https.onCall(async (data, context) => {
  // 1. Auth & Admin Check
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Must be logged in.");
  }

  const userRef = db.collection("users").doc(context.auth.uid);
  const userDoc = await userRef.get();
  if (userDoc.data()?.role !== "admin") {
    forbidden("Only administrators can assign startup numbers retroactively.");
  }

  const startupId = data?.startupId as string | undefined;

  // 2. Identify startups needing a number
  let snapshots;
  if (startupId) {
    const doc = await db.collection("startups").doc(startupId).get();
    if (!doc.exists || (doc.data()?.startupNumber !== "FDR-000000" && doc.data()?.startupNumber)) {
      return success({ count: 0 }, "Startup already has a number or does not exist.");
    }
    snapshots = { docs: [doc] };
  } else {
    snapshots = await db.collection("startups")
      .where("startupNumber", "==", "FDR-000000")
      .get();
  }

  if (snapshots.docs.length === 0) {
    return success({ count: 0 }, "No startups require number assignment.");
  }

  let assignedCount = 0;

  // 3. Process in individual transactions to ensure unique numbers
  for (const doc of snapshots.docs) {
    await db.runTransaction(async (transaction) => {
      const counterRef = db.collection("_counters").doc("startups");
      const counterDoc = await transaction.get(counterRef);
      
      let nextNumber = 1;
      if (counterDoc.exists) {
        nextNumber = (counterDoc.data()?.lastNumber ?? 0) + 1;
      }
      
      const formattedNumber = `FDR-${nextNumber.toString().padStart(6, "0")}`;

      transaction.update(counterRef, { lastNumber: nextNumber });
      transaction.update(doc.ref, { startupNumber: formattedNumber });
    });
    assignedCount++;
  }

  return success({ count: assignedCount }, `Successfully assigned numbers to ${assignedCount} startups.`);
});
