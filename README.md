# bug-severity

A [Rein](https://github.com/tupe12334/rein) program. It answers one question: how severe is this bug?

## Install

```sh
rein install -g github:rein-pdm/rein-bug-severity#v0.1.1
```

## Answer

Give it the repository and the subject (a pull request link, an issue link or a task file path). It ends with one JSON object, as text:

```json
{"severity": "major", "evidence": "the export drops the last row"}
```

| Severity | Meaning |
| --- | --- |
| `critical` | The deployed production system shows the bug now, or it blocks the software factory. A command that the agent ran shows it. For a Rein program, production is the installed release. |
| `major` | Wrong behaviour with no easy workaround. Production works and the factory moves. |
| `minor` | Wrong behaviour with a workaround, or in a narrow case. |
| `patch` | Wording, logs or looks. No wrong behaviour. |

[verdict.rein](verdict.rein) picks the severity from yes/no facts. When the subject does not open, the answer is `major` and the evidence starts with `not checked:`.

## Use

From a program, give the result a type. Rein then asks the agent for `r`, and `r.severity` works in a condition:

```ts
import { main as bug_severity } from "bug-severity";

interface Severity {
  /** The severity it answered. */
  severity: "patch" | "minor" | "major" | "critical";
  /** Its evidence, copied. */
  evidence: string;
}

/** The severity of the bug. */
const r: Severity = await bug_severity(repo=repo, subject=subject);
```

From a shell:

```sh
rein step --flow bug-severity --input repo=<owner/name> --input subject=<link> --json
```

The program changes nothing and posts nothing. Whether one review point is Critical is [critical-gate](https://github.com/tupe12334/rein-critical-gate).

## Test

```sh
sh scripts/test.sh
```

`.githooks/pre-push` runs the same checks.

## License

[PolyForm Shield 1.0.0](LICENSE).
