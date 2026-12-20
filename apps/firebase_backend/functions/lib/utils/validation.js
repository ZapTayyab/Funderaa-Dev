"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getRoundInvestorsSchema = exports.getPlatformMetricsSchema = exports.makeInvestmentSchema = exports.createRoundSchema = exports.moderateStartupSchema = exports.updateStartupSchema = exports.createStartupSchema = void 0;
exports.validate = validate;
const zod_1 = require("zod");
const helpers_1 = require("./helpers");
function validate(schema, data) {
    const result = schema.safeParse(data);
    if (!result.success) {
        const messages = result.error.errors
            .map((e) => `${e.path.join(".")}: ${e.message}`)
            .join(", ");
        (0, helpers_1.badRequest)(`Validation failed: ${messages}`);
    }
    return result.data;
}
// ── Shared schemas ───────────────────────────────────────────
exports.createStartupSchema = zod_1.z.object({
    name: zod_1.z.string().min(2).max(100),
    description: zod_1.z.string().min(20).max(2000),
    industry: zod_1.z.string().min(2).max(50),
    website: zod_1.z.string().url().optional().or(zod_1.z.literal("")),
    location: zod_1.z.string().max(100).optional(),
    teamSize: zod_1.z.number().int().min(1).max(10000),
    // Legal identity
    businessRegNumber: zod_1.z.string().optional().or(zod_1.z.literal("")),
    countryOfRegistration: zod_1.z.string().optional().or(zod_1.z.literal("")),
    yearFounded: zod_1.z.number().int().optional(),
    businessType: zod_1.z.string().optional().or(zod_1.z.literal("")),
    // Founder verification
    founderLegalName: zod_1.z.string().min(2),
    founderCNIC: zod_1.z.string().regex(/^\w{5,15}$|^\d{5}-\d{7}-\d{1}$/, "Invalid ID format"), // allow passport or cnic
    founderLinkedIn: zod_1.z.string().url(),
    founderPhone: zod_1.z.string().min(10),
    // Startup credibility
    currentStage: zod_1.z.string().optional().or(zod_1.z.literal("")),
    monthlyRevenue: zod_1.z.string().optional().or(zod_1.z.literal("")),
    customerCount: zod_1.z.number().int().optional(),
    previousFunding: zod_1.z.number().optional(),
    teamFullTime: zod_1.z.number().int().optional(),
    teamPartTime: zod_1.z.number().int().optional(),
    // Financial
    targetAmount: zod_1.z.number().min(5000).max(5000000).optional(),
    equityOffered: zod_1.z.number().min(1).max(40).optional(),
    useOfFunds: zod_1.z.record(zod_1.z.number()).optional(),
    projectedRevenue: zod_1.z.string().optional().or(zod_1.z.literal("")),
    burnRate: zod_1.z.number().optional(),
    // Legal declarations
    declarationSignature: zod_1.z.string().min(2),
});
exports.updateStartupSchema = zod_1.z.object({
    startupId: zod_1.z.string().min(1),
    name: zod_1.z.string().min(2).max(100).optional(),
    description: zod_1.z.string().min(20).max(2000).optional(),
    industry: zod_1.z.string().min(2).max(50).optional(),
    website: zod_1.z.string().url().optional().or(zod_1.z.literal("")),
    location: zod_1.z.string().max(100).optional(),
    teamSize: zod_1.z.number().int().min(1).max(10000).optional(),
});
exports.moderateStartupSchema = zod_1.z.object({
    startupId: zod_1.z.string().min(1),
    action: zod_1.z.enum(["approve", "reject", "suspend"]),
    note: zod_1.z.string().max(500).optional(),
});
exports.createRoundSchema = zod_1.z.object({
    startupId: zod_1.z.string().min(1),
    title: zod_1.z.string().min(2).max(100),
    targetAmount: zod_1.z.number().min(1000),
    minInvestment: zod_1.z.number().min(1),
    deadline: zod_1.z.string().datetime().or(zod_1.z.string().min(1)),
});
exports.makeInvestmentSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
    startupId: zod_1.z.string().min(1),
    amount: zod_1.z.number().min(1),
    investmentId: zod_1.z.string().optional(),
});
exports.getPlatformMetricsSchema = zod_1.z.object({}).optional();
exports.getRoundInvestorsSchema = zod_1.z.object({
    roundId: zod_1.z.string().min(1),
});
//# sourceMappingURL=validation.js.map