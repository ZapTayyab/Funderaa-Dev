import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";
import { db } from "../utils/helpers";
import { COLLECTIONS, IdempotencyStatus } from "./types";

type IdempotencyDoc = {
  key: string;
  status: IdempotencyStatus;
  createdAt: admin.firestore.FieldValue | admin.firestore.Timestamp;
  completedAt?: admin.firestore.FieldValue | admin.firestore.Timestamp;
  result?: unknown;
  error?: { message: string; stack?: string };
  meta?: Record<string, unknown>;
};

// A "running" marker older than this is considered abandoned (e.g. the
// function crashed or timed out) and may be taken over by a new invocation.
const STALE_RUNNING_MS = 10 * 60 * 1000;

function isStaleRunning(data: Partial<IdempotencyDoc>): boolean {
  const createdAt = data.createdAt as admin.firestore.Timestamp | undefined;
  if (!createdAt || typeof createdAt.toMillis !== "function") return false;
  return Date.now() - createdAt.toMillis() > STALE_RUNNING_MS;
}

export async function runIdempotent<T>(params: {
  key: string;
  handler: () => Promise<T>;
  meta?: Record<string, unknown>;
}): Promise<T> {
  const key = params.key;
  const docRef = db.collection(COLLECTIONS.idempotencyKeys).doc(key);

  // Fast path: if already completed, return stored result.
  const existing = await docRef.get();
  if (existing.exists) {
    const data = existing.data() as Partial<IdempotencyDoc> | undefined;
    if (data?.status === "completed" && data.result !== undefined) {
      return data.result as T;
    }
    if (data?.status === "running") {
      if (!isStaleRunning(data)) {
        throw new functions.https.HttpsError(
          "resource-exhausted",
          "Idempotent operation is already in progress.",
          { errorCode: "idempotency_in_progress" },
        );
      }
    }
    // Note: We allow "failed" attempts (and abandoned "running" attempts)
    // to be retried so that bug fixes can be applied and re-run.
  }

  // Create "running" doc transactionally to prevent concurrent executions.
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(docRef);
    if (snap.exists) {
      const d = snap.data() as Partial<IdempotencyDoc>;
      if (d.status === "completed" && d.result !== undefined) {
        return;
      }
      if (d.status === "running" && !isStaleRunning(d)) {
        throw new functions.https.HttpsError(
          "resource-exhausted",
          "Idempotent operation is already running.",
        );
      }
    }
    const initial: IdempotencyDoc = {
      key,
      status: "running",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      meta: params.meta,
    };
    tx.set(docRef, initial);
  });

  try {
    const result = await params.handler();

    // Persisting the idempotency record must never fail the actual business
    // operation that already committed. Best-effort only.
    try {
      await docRef.set(
        {
          status: "completed",
          completedAt: admin.firestore.FieldValue.serverTimestamp(),
          result,
          error: admin.firestore.FieldValue.delete(),
        },
        { merge: true },
      );
    } catch (persistErr) {
      functions.logger.error(
        `Failed to persist idempotency result for key=${key}`,
        persistErr,
      );
    }
    return result;
  } catch (err: any) {
    functions.logger.error(
      `Idempotent handler failed for key=${key}`,
      err,
    );
    try {
      await docRef.set(
        {
          status: "failed",
          completedAt: admin.firestore.FieldValue.serverTimestamp(),
          error: {
            message: String(err?.message ?? err),
            stack: String(err?.stack ?? ""),
          },
          result: admin.firestore.FieldValue.delete(),
        },
        { merge: true },
      );
    } catch (persistErr) {
      functions.logger.error(
        `Failed to persist idempotency failure for key=${key}`,
        persistErr,
      );
    }
    throw err;
  }
}

