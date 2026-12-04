import { Errors, formatInlineError } from "efa-error-ts";

interface Env {
    FORWARD_TO: string;
}

const SUBJECT_PREFIX = "[EFA/Security]";

export default {
    async email(message: ForwardableEmailMessage, env: Env, _ctx: ExecutionContext) {
        const subject = message.headers.get("subject") ?? "";

        if (subject.startsWith(SUBJECT_PREFIX)) {
            await message.forward(env.FORWARD_TO);
        } else {
            const error = Errors.emailFilterSubjectPrefix({ requiredPrefix: SUBJECT_PREFIX });
            message.setReject(formatInlineError(error, "en"));
        }
    },
};
