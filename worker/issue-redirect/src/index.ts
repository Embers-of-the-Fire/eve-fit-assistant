import { Hono } from "hono";
import { cors } from "hono/cors";
import type { z } from "zod";
import { IssueRedirectErrors, registeredErrorFields } from "./errors.js";
import { formatIssueBody, resolveLabels, resolveTitle } from "./format.js";
import { createIssue, validateConfig } from "./github.js";
import {
    AgentFeedbackSchema,
    BugReportSchema,
    DocsFlagSchema,
    DocsQuestionSchema,
    FeatureRequestSchema,
    PlatformFeedbackSchema,
} from "./schema.js";
import type { ErrorResponse, IssueRequest, IssueResult, TemplateType } from "./types.js";

interface Env {
    GITHUB_APP_ID?: string;
    GITHUB_APP_PRIVATE_KEY?: string;
    GITHUB_APP_INSTALLATION_ID?: string;
    GITHUB_REPO_OWNER?: string;
    GITHUB_REPO_NAME?: string;
}

const app = new Hono<{ Bindings: Env }>();

app.use("*", cors());

async function handleCreateIssue(
    c: import("hono").Context<{ Bindings: Env }>,
    type: TemplateType,
    schema: z.ZodTypeAny,
) {
    let body: unknown;
    try {
        body = await c.req.json();
    } catch {
        const err: ErrorResponse = {
            error: "Invalid JSON body",
            ...registeredErrorFields(IssueRedirectErrors.invalidJson()),
        };
        return c.json(err, 400);
    }

    const parsed = schema.safeParse(body);
    if (!parsed.success) {
        const details = parsed.error.issues.map((issue) => ({
            path: issue.path.join("."),
            message: issue.message,
        }));
        const err: ErrorResponse = {
            error: "Validation failed",
            details,
            ...registeredErrorFields(IssueRedirectErrors.validationFailed()),
        };
        return c.json(err, 400);
    }

    const req = parsed.data as IssueRequest;

    const configResult = validateConfig(c.env as unknown as Record<string, string | undefined>);
    if (!configResult.valid) {
        const err: ErrorResponse = {
            error: "Server misconfigured",
            details: `Missing required environment variables: ${configResult.missing.join(", ")}`,
            ...registeredErrorFields(IssueRedirectErrors.misconfigured()),
        };
        return c.json(err, 500);
    }

    try {
        const title = resolveTitle(type, req);
        const issueBody = formatIssueBody(type, req);
        const labels = resolveLabels(type, req);

        const result = await createIssue(configResult.config, title, issueBody, labels);

        const resp: IssueResult = {
            issue_url: result.issue_url,
            issue_number: result.issue_number,
        };
        return c.json(resp, 201);
    } catch (error) {
        // Upstream GitHub faults are unexpected failures: log the real cause
        // server-side and scrub it from the client response.
        console.error("Failed to create issue", error);
        const err: ErrorResponse = {
            error: "Failed to create issue",
            ...registeredErrorFields(IssueRedirectErrors.unexpected()),
        };
        return c.json(err, 502);
    }
}

app.post("/bug-report", (c) => handleCreateIssue(c, "bug_report", BugReportSchema));

app.post("/feature-request", (c) => handleCreateIssue(c, "feature_request", FeatureRequestSchema));

app.post("/docs-flag", (c) => handleCreateIssue(c, "docs_flag", DocsFlagSchema));

app.post("/docs-question", (c) => handleCreateIssue(c, "docs_question", DocsQuestionSchema));

app.post("/agent-feedback", (c) => handleCreateIssue(c, "agent_feedback", AgentFeedbackSchema));

app.post("/platform-feedback", (c) =>
    handleCreateIssue(c, "platform_feedback", PlatformFeedbackSchema),
);

app.onError((err, c) => {
    console.error("Unhandled error", err);
    const resp: ErrorResponse = {
        error: "Internal server error",
        ...registeredErrorFields(IssueRedirectErrors.unexpected()),
    };
    return c.json(resp, 500);
});

const root = new Hono<{ Bindings: Env }>();
root.route("/issue-redirect", app);
export default root;
