import * as functions from "firebase-functions/v1";
import { validate, getRoundInvestorsSchema } from "../utils/validation";
import { db, forbidden, notFound, requireAuth, success } from "../utils/helpers";
import { COLLECTIONS } from "../payments/types";

export const getRoundInvestors = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const input = validate(getRoundInvestorsSchema, data) as { roundId: string };

  const roundRef = db.collection(COLLECTIONS.fundingRounds).doc(input.roundId);
  const roundSnap = await roundRef.get();
  if (!roundSnap.exists) {
    notFound("Funding round not found.");
  }

  const round = roundSnap.data() as any;
  const startupId = round.startupId as string;
  const startupSnap = await db.collection(COLLECTIONS.startups).doc(startupId).get();
  if (!startupSnap.exists) {
    notFound("Startup not found.");
  }

  const startup = startupSnap.data() as any;
  if (startup.founderId !== uid) {
    forbidden("Only the startup founder can view round investors.");
  }

  const investmentsSnap = await db
    .collection(COLLECTIONS.investments)
    .where("roundId", "==", input.roundId)
    .get();

  const grouped: Record<string, { investorId: string; investorName: string; amount: number }> = {};

  investmentsSnap.forEach((doc) => {
    const inv = doc.data() as any;
    const paymentStatus = (inv.paymentStatus as string) || "";
    const status = (inv.status as string) || "";

    const isEligible =
      paymentStatus === "approved" ||
      paymentStatus === "committed" ||
      status === "confirmed";

    if (!isEligible) return;

    const investorId = inv.investorId as string;
    if (!investorId) return;

    const amount = Number(inv.amount || 0);
    if (!grouped[investorId]) {
      grouped[investorId] = {
        investorId,
        investorName: inv.investorName || "Investor",
        amount,
      };
    } else {
      grouped[investorId].amount += amount;
    }
  });

  const investors = Object.values(grouped);
  return success({ investors });
});
