import * as functions from "firebase-functions/v1";
import * as admin from "firebase-admin";

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

export const onUserCreated = functions.auth.user().onCreate(async (user) => {
  const { uid, email, displayName } = user;

  functions.logger.info(`New user created: ${uid} (${email})`);

  try {
    // Check if document already exists (Flutter app may have created it)
    const existing = await db.collection("users").doc(uid).get();
    if (existing.exists) {
      functions.logger.info(`User document already exists for ${uid}, skipping`);
      return;
    }

    // Only create if Flutter didn't already create with correct role
    await db.collection("users").doc(uid).set({
      uid,
      email: email ?? "",
      displayName: displayName ?? email?.split("@")[0] ?? "User",
      role: "investor", // fallback only
      isVerified: false,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    functions.logger.info(`User document created for ${uid}`);
  } catch (err) {
    functions.logger.error(`Failed to create user document for ${uid}`, err);
  }
});