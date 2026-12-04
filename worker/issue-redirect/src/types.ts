import type { JsonValue } from "efa-error-ts";
import type { z } from "zod";
import type {
    AgentFeedbackSchema,
    BugReportSchema,
    DocsFlagSchema,
    DocsQuestionSchema,
    FeatureRequestSchema,
    PlatformFeedbackSchema,
} from "./schema.js";

export type BugReport = z.infer<typeof BugReportSchema>;
export type FeatureRequest = z.infer<typeof FeatureRequestSchema>;
export type DocsFlag = z.infer<typeof DocsFlagSchema>;
export type DocsQuestion = z.infer<typeof DocsQuestionSchema>;
export type AgentFeedback = z.infer<typeof AgentFeedbackSchema>;
export type PlatformFeedback = z.infer<typeof PlatformFeedbackSchema>;

export type IssueRequest =
    | BugReport
    | FeatureRequest
    | DocsFlag
    | DocsQuestion
    | AgentFeedback
    | PlatformFeedback;

export type TemplateType =
    | "bug_report"
    | "feature_request"
    | "docs_flag"
    | "docs_question"
    | "agent_feedback"
    | "platform_feedback";

export interface IssueResult {
    issue_url: string;
    issue_number: number;
}

export interface ErrorResponse {
    error: string;
    details?: unknown;
    // Additive registered identity (see docs/dev/error-registry.md); absent
    // only on replies from unmigrated deployments.
    error_id?: number;
    tag?: string;
    attributes?: Record<string, JsonValue>;
}
