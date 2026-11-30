<script lang="ts">
import { type ErrorInfo, formatInlineError, resolveErrorContent } from "efa-error-ts";
import { locale, t } from "../lib/i18n.svelte";

interface Props {
    error: ErrorInfo;
}

const { error }: Props = $props();
let showDetails = $state(false);
const content = $derived(resolveErrorContent(error, locale.current));
const inlineMessage = $derived(formatInlineError(error, locale.current));
</script>

<div
    role="alert"
    class="mb-4 rounded border border-console-danger/50 bg-console-danger/10 px-3 py-2 text-sm text-console-danger"
>
    <p class="font-semibold">{content.title}</p>
    <p class="mt-1">{inlineMessage}</p>
    <button
        type="button"
        class="mt-2 text-xs underline underline-offset-2"
        aria-expanded={showDetails}
        onclick={() => (showDetails = !showDetails)}
    >
        {showDetails ? t("errorHideDetailsAction") : t("errorDetailsAction")}
    </button>
    {#if showDetails}
        <div class="mt-2 border-t border-console-danger/30 pt-2 font-mono text-xs break-all">
            <div>ErrorID {error.id} · {error.tag}</div>
            {#each content.definition.attributes as attribute (attribute.name)}
                {#if !content.isFallback && Object.hasOwn(error.attributes, attribute.name)}
                    <div>{attribute.name}={String(error.attributes[attribute.name])}</div>
                {/if}
            {/each}
            <div>{t("errorManualEntry")}: {content.manualId}</div>
        </div>
    {/if}
</div>
