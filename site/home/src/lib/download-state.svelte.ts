import type { ErrorInfo } from "efa-error-ts";

export type VariantInfo = {
    identifier: string;
    content_hash: string;
    size: number;
    download_url: string;
};

export type ArtifactInfo = {
    id: string;
    version: string;
    android: Record<string, VariantInfo> | null;
    linux: Record<string, VariantInfo> | null;
    windows: Record<string, VariantInfo> | null;
};

export type PageState = "loading" | "loaded" | "error" | "empty";

let _state = $state<PageState>("loading");
let _channels = $state<string[]>([]);
let _artifacts = $state<Record<string, ArtifactInfo>>({});
// Registered identity of the last load failure; null while loading, on
// success, and for legacy responses without an additive identity.
let _error = $state<ErrorInfo | null>(null);
// Initialized from the artifacts response's defaultChannel; no local seed.
let _activeChannel = $state("");

export const downloadState = {
    get state() {
        return _state;
    },
    set state(val: PageState) {
        _state = val;
    },
    get channels() {
        return _channels;
    },
    set channels(val: string[]) {
        _channels = val;
    },
    get artifacts() {
        return _artifacts;
    },
    set artifacts(val: Record<string, ArtifactInfo>) {
        _artifacts = val;
    },
    get error() {
        return _error;
    },
    set error(val: ErrorInfo | null) {
        _error = val;
    },
    get activeChannel() {
        return _activeChannel;
    },
    set activeChannel(val: string) {
        _activeChannel = val;
    },
};
