import * as functions from "firebase-functions/v1";
import { z } from "zod";
import { validate } from "../utils/validation";
import { db, FieldValue, requireRole, success } from "../utils/helpers";
import { COLLECTIONS } from "../payments/types";

export const initiateDistributionSchema = z.object({
  roundId: z.string().min(1),
  startupId: z.string().min(1),
  startupName: z.string().min(1),
  investors: z
    .array(
      z.object({
        investorId: z.string().min(1),
        investmentIds: z.array(z.string().min(1)).min(1),
        profitAmountUsd: z.number().positive(),
        ownershipPercent: z.number().min(0),
        ownershipBasisPoints: z.number().int().min(0),
        companyValuationAtDistribution: z.number().positive(),
      }),
    )
    .min(1),
});

export type InitiateDistributionInput = z.infer<
  typeof initiateDistributionSchema
>;

export const initiateDistribution = functions.https.onCall(
  async (data, context) => {
    const uid = requireRole(context, "entrepreneur");
    const input = validate(
      initiateDistributionSchema,
      data,
    ) as InitiateDistributionInput;

    const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(input.roundId);
    const roundSnap = await roundRef.get();
    if (!roundSnap.exists) {
      throw new functions.https.HttpsError(
        "not-found",
        "Funding round not found",
      );
    }

    const round = roundSnap.data()!;
    if (round.founderId !== uid) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Only the round founder can initiate distributions",
      );
    }

    const batch = db.batch();

    for (const inv of input.investors) {
      for (const investmentId of inv.investmentIds) {
        const invRef = db
          .collection(COLLECTIONS.investments)
          .doc(investmentId);
        batch.update(invRef, {
          distributionStatus: "profit_available",
          profitAmountUsd: inv.profitAmountUsd,
          ownershipPercent: inv.ownershipPercent,
          ownershipBasisPoints: inv.ownershipBasisPoints,
          companyValuationAtDistribution: inv.companyValuationAtDistribution,
        });
      }

      const notifRef = db.collection(COLLECTIONS.notifications).doc();
      batch.set(notifRef, {
        userId: inv.investorId,
        type: "profit_available",
        title: "Profit Available for Distribution",
        message: `${input.startupName} has initiated a profit distribution. Submit your payout details to receive your funds.`,
        read: false,
        createdAt: FieldValue.serverTimestamp(),
        metadata: {
          roundId: input.roundId,
          startupId: input.startupId,
        },
      });
    }

    batch.update(roundRef, {
      totalDistributedUsd: FieldValue.increment(
        input.investors.reduce((s, i) => s + i.profitAmountUsd, 0),
      ),
      lastDistributionAt: FieldValue.serverTimestamp(),
      distributionCount: FieldValue.increment(1),
    });

    await batch.commit();

    return success(
      { count: input.investors.length },
      `Distribution initiated for ${input.investors.length} investor(s)`,
    );
  },
);
