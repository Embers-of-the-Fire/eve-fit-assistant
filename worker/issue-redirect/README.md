# issue-redirect

Cloudflare Worker that receives form submissions and creates GitHub issues via the GitHub App API.

Target repo: `Embers-of-the-Fire/eve-fit-assistant`

## API

### `POST /bug-report`

Create a bug report issue. The issue title is derived server-side as `[Bug]: <title>`, and
the body mirrors the repository's GitHub bug-report issue form: `###`-level section
headings in template order, with empty optional fields rendered as `_No response_`.
Default labels: `T-Bug`, `V-Needs Triage`.

```json
{
    "title": "App crashes on startup",
    "language": "en",
    "summary": "App crashes on startup",
    "steps": "1. Open app\n2. Observe crash",
    "expected": "App opens normally",
    "actual": "App shows white screen and exits",
    "platform": "Android",
    "version": "0.1.0",
    "logs": "Error: null pointer exception",
    "metadata": {
        "os_version": "Android 14",
        "app_version": "0.1.0"
    }
}
```

`metadata` is optional and restricted to an allowlist of system keys (`os_version`,
`app_version`) with short string values; requests carrying any other metadata key are
rejected with a validation error. Free-form or contact metadata is not accepted.

### `POST /feature-request`

Create a feature request issue. The issue title is derived server-side as
`[Feature]: <title>`, and the body mirrors the repository's GitHub feature-request issue
form (`### Problem to Solve` / `### Proposed Solution` / `### Alternatives Considered` /
`### Use Case / Impact` / `### Mockups / References / Extra Context`, with empty optional
fields rendered as `_No response_`). Default labels: `T-Feature`, `V-Needs Triage`.

```json
{
    "title": "Add sort-by-DPS toggle",
    "language": "en",
    "problem": "Cannot sort fits by DPS",
    "proposal": "Add a sort-by-DPS toggle",
    "impact": "Helps quickly find the best fit",
    "alternatives": "Could also sort by EHP",
    "extra": "See mockup at ..."
}
```

### `POST /docs-flag`

Flag a docs page (outdated/wrong content). The issue title is derived server-side as
`[Docs] <topic>`; flag vs. question is distinguished via labels.
Default labels: `F-App`, `T-Docs`, `T-Bug`, `V-Needs Triage`.

```json
{
    "topic": "Outdated capacitor description",
    "language": "en",
    "pagePath": "/docs/fitting/capacitor",
    "pageId": "fitting-capacitor",
    "content": "The recharge rate section describes pre-patch behavior"
}
```

### `POST /docs-question`

Ask a question about the docs. The issue title is derived server-side as
`[Docs] <topic>`. Default labels: `F-App`, `T-Docs`, `T-Question`, `V-Needs Triage`.

```json
{
    "topic": "How is falloff calculated?",
    "language": "en",
    "content": "The turret page does not explain how falloff affects hit chance"
}
```

### `POST /agent-feedback`

Create an AI-usage feedback issue. The issue title is derived server-side as
`[Feedback/Agent]: <title>`. Default labels: `C-Feedback`, `V-Needs Triage`.

`body` is the user's feedback text. `dialog` is optional: when present (an exported chat
transcript in markdown), the issue body is structured as `### Description` / `### Dialog`
with the transcript wrapped in a collapsed `<details>` block; otherwise the body is used
as-is. The metadata footer is rendered with a `<small>` tag.

```json
{
    "title": "Agent suggested the wrong module",
    "language": "en",
    "body": "The agent kept recommending a module that does not fit the ship.",
    "dialog": "**User:**\n...\n\n**Assistant:**\n...",
    "metadata": {
        "os_version": "Android 14",
        "app_version": "0.1.0"
    }
}
```

### `POST /platform-feedback`

Create a feedback issue about the online platform site. The issue title is derived
server-side as `[Feedback/Platform]: <title>`. Default labels: `C-Feedback`, `F-Site`,
`V-Needs Triage`.

`body` is the user's feedback text, rendered under a `### Feedback` heading. The metadata
footer is rendered with a `<small>` tag.

```json
{
    "title": "Ship directory search ignores case inconsistently",
    "language": "en",
    "body": "Searching the ship directory behaves differently depending on input casing."
}
```

### Response

#### Success (201)

```json
{
    "issue_url": "https://github.com/Embers-of-the-Fire/eve-fit-assistant/issues/42",
    "issue_number": 42
}
```

#### Validation Error (400)

```json
{
    "error": "Validation failed",
    "details": [{ "path": "summary", "message": "summary is required" }]
}
```

#### Config Error (500)

```json
{
    "error": "Server misconfigured",
    "details": "Missing required environment variables: GITHUB_APP_ID, GITHUB_APP_PRIVATE_KEY"
}
```

## Setup

### 1. Register a GitHub App

1. Go to your user or organization **Settings > Developer settings > GitHub Apps > New GitHub App**.

2. Fill in the form:
    - **GitHub App name:** `issue-redirect` (or any name)
    - **Homepage URL:** your project URL
    - **Webhook:** uncheck "Active" (not needed)

3. Under **Repository permissions**, set:
    - **Issues:** Read & Write

4. Under **Where can this GitHub App be installed?**, choose **Only on this account**.

5. Click **Create GitHub App**.

6. After creation, note the **App ID** at the top of the page — this is `GITHUB_APP_ID`.

7. Scroll down to **Private keys** and click **Generate a private key**. A `.pem` file will download. Copy its full contents (including `-----BEGIN RSA PRIVATE KEY-----` and `-----END RSA PRIVATE KEY-----`) — this is `GITHUB_APP_PRIVATE_KEY`.

8. Go to the **Install App** tab in the sidebar, click **Install** next to your account, and select the repository `Embers-of-the-Fire/eve-fit-assistant`. Click **Install**.

9. After installation, you will be redirected to the installation page. The URL looks like:
   `https://github.com/settings/installations/12345678`

    The number at the end is your `GITHUB_APP_INSTALLATION_ID`.

### 2. Configure Secrets

**Development** — copy `.dev.vars.example` to `.dev.vars` and fill in:

```bash
cp .dev.vars.example .dev.vars
```

**Production** — use `wrangler secret put`:

```bash
wrangler secret put GITHUB_APP_ID
wrangler secret put GITHUB_APP_PRIVATE_KEY
wrangler secret put GITHUB_APP_INSTALLATION_ID
```

### 3. Develop

```bash
pnpm --filter issue-redirect dev
```

or from repo root:

```bash
pnpm dev:redirect
```

### 4. Deploy

Generate the required bindings and check the Worker before deploying:

```bash
./build.sh
pnpm --filter issue-redirect deploy
```

For Cloudflare Git integration, use `./build.sh` as the build command and
`pnpm exec wrangler deploy` as the deploy command.
