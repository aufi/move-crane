# Crane Fullsend run inventory, November 24, 2026

Snapshot collected at 08:05 UTC on November 24, 2026. The API still listed 55 runs when rechecked during the analysis. All times below are UTC.

## Coverage and exact downloaded output

- Repository: `migtools/crane`.
- Workflow `fullsend`, ID `424801033`: all 55 API-listed runs, November 20 through November 24. Every run has attempt number 1.
- Workflow `Prioritize`, ID `427880556`: zero runs.
- Downloaded the GitHub log ZIP for every listed run and all seven listed artifacts. No download failed. ZIPs for fully skipped workflows can be empty.
- Workflow conclusions are 27 success, 26 skipped, one failure, and one cancellation. Seven runs completed inference. One additional review job was cancelled with zero steps. The other 47 workflows started no agent job.
- Standalone Vertex WIF smoke tests are a separate workflow and are outside these Fullsend totals.

The exact downloaded bytes and extracted files are available locally at:

```text
/tmp/opencode/crane-fullsend-audit-2026-11-24/
  workflows.json
  runs.json
  manifest.json
  summary.json
  <run-id>/
    jobs.json
    artifacts.json
    download.json
    logs.zip
    logs/
    artifact-<artifact-id>.zip
    artifact-<artifact-id>/
```

`manifest.json` records the byte count and SHA-256 of each original ZIP. The 62 downloaded ZIPs total 3,640,509 bytes. They retain GitHub's own masking and any Fullsend artifact filtering. The extracted originals were not edited. Derived `.tools.json`, `summary.json`, and `detail.json` files are analysis aids, not original logs.

GitHub job logs contain the workflow output. The artifacts additionally contain the model event stream, parent and child transcripts, `metrics.json`, telemetry, final result JSON, and sandbox logs. Both were inspected for this analysis. Some downloaded JSONL records are malformed JSON; the analysis retained the original bytes, used other valid records for those steps, and did not assume that a missing parsed record meant a missing tool call.

Use the run links below to inspect jobs and download logs in GitHub. To fetch a particular original log ZIP again:

```bash
gh api 'repos/migtools/crane/actions/runs/45211618845/logs' > /tmp/fullsend-45211618845-logs.zip
gh run download 45211618845 --repo migtools/crane --dir /tmp/fullsend-45211618845-artifacts
```

GitHub log and artifact availability is subject to repository retention. The local snapshot preserves what was available at collection time.

## Runs with completed inference and full artifacts

| Run | Agent | Subject | Artifact |
| --- | --- | --- | --- |
| [45217344740](https://github.com/migtools/crane/actions/runs/45217344740) | triage | Issue #822, re-triage after edit | [14837898847](https://github.com/migtools/crane/actions/runs/45217344740/artifacts/14837898847) |
| [45211618845](https://github.com/migtools/crane/actions/runs/45211618845) | review | PR #1158, module path unit test | [14838156009](https://github.com/migtools/crane/actions/runs/45211618845/artifacts/14838156009) |
| [45210107091](https://github.com/migtools/crane/actions/runs/45210107091) | code | Issue #822, create PR #1158 | [14835704083](https://github.com/migtools/crane/actions/runs/45210107091/artifacts/14835704083) |
| [45209090734](https://github.com/migtools/crane/actions/runs/45209090734) | review | PR #885, GK filtering E2E | [14837055367](https://github.com/migtools/crane/actions/runs/45209090734/artifacts/14837055367) |
| [45208453175](https://github.com/migtools/crane/actions/runs/45208453175) | triage | Issue #822, manual request | [14834702470](https://github.com/migtools/crane/actions/runs/45208453175/artifacts/14834702470) |
| [45204552514](https://github.com/migtools/crane/actions/runs/45204552514) | triage | Issue #1157, re-triage after edit | [14834285791](https://github.com/migtools/crane/actions/runs/45204552514/artifacts/14834285791) |
| [45202357811](https://github.com/migtools/crane/actions/runs/45202357811) | triage | Issue #1157, initial triage | [14832656556](https://github.com/migtools/crane/actions/runs/45202357811/artifacts/14832656556) |

## All workflow runs, newest first

`No agent` means no Triage, Review, Code, Fix, Retro, or Prioritize job started. A successful routing workflow is not an inference run. The installation subject refers to PR #1155.

| Run | Created UTC | Event | Workflow result | Agent execution / subject |
| --- | --- | --- | --- | --- |
| [45297862371](https://github.com/migtools/crane/actions/runs/45297862371) | 11-24 00:31:34 | pull_request_review | success | No agent; mover pod diagnostics PR |
| [45297228689](https://github.com/migtools/crane/actions/runs/45297228689) | 11-24 00:26:55 | issue_comment | skipped | No agent; mover pod diagnostics PR |
| [45297091925](https://github.com/migtools/crane/actions/runs/45297091925) | 11-24 00:25:53 | pull_request | skipped | No agent; mover pod diagnostics PR |
| [45217987859](https://github.com/migtools/crane/actions/runs/45217987859) | 11-23 16:34:15 | issue_comment | skipped | No agent; issue #822 |
| [45217981204](https://github.com/migtools/crane/actions/runs/45217981204) | 11-23 16:34:14 | issues | success | No agent; issue #822 |
| [45217840336](https://github.com/migtools/crane/actions/runs/45217840336) | 11-23 16:33:28 | pull_request_review | success | No agent; BuildConfig to Shipwright CI PR |
| [45217584156](https://github.com/migtools/crane/actions/runs/45217584156) | 11-23 16:32:04 | issue_comment | skipped | No agent; issue #822 |
| [45217344740](https://github.com/migtools/crane/actions/runs/45217344740) | 11-23 16:30:48 | issues | success | Triage; issue #822 |
| [45215165210](https://github.com/migtools/crane/actions/runs/45215165210) | 11-23 16:19:17 | pull_request_review | success | No agent; PR #1158 |
| [45213690477](https://github.com/migtools/crane/actions/runs/45213690477) | 11-23 16:11:33 | pull_request | success | No agent; PR #1158 |
| [45213673682](https://github.com/migtools/crane/actions/runs/45213673682) | 11-23 16:11:27 | issue_comment | skipped | No agent; PR #1158 |
| [45213666091](https://github.com/migtools/crane/actions/runs/45213666091) | 11-23 16:11:24 | issue_comment | skipped | No agent; PR #1158 |
| [45213662057](https://github.com/migtools/crane/actions/runs/45213662057) | 11-23 16:11:23 | pull_request | success | No agent; PR #1158 |
| [45211937594](https://github.com/migtools/crane/actions/runs/45211937594) | 11-23 16:02:23 | issue_comment | skipped | No agent; PR #1158 |
| [45211648102](https://github.com/migtools/crane/actions/runs/45211648102) | 11-23 16:00:53 | issue_comment | skipped | No agent; PR #1158 |
| [45211621914](https://github.com/migtools/crane/actions/runs/45211621914) | 11-23 16:00:46 | pull_request | cancelled | Review cancelled before any steps; PR #1158 |
| [45211618845](https://github.com/migtools/crane/actions/runs/45211618845) | 11-23 16:00:45 | pull_request | success | Review; PR #1158 |
| [45211597961](https://github.com/migtools/crane/actions/runs/45211597961) | 11-23 16:00:38 | issue_comment | failure | No agent; fork PR #885 fix blocked |
| [45211253345](https://github.com/migtools/crane/actions/runs/45211253345) | 11-23 15:58:47 | pull_request_review | success | No agent; PR #885 |
| [45211235381](https://github.com/migtools/crane/actions/runs/45211235381) | 11-23 15:58:41 | issue_comment | skipped | No agent; PR #885 |
| [45211226860](https://github.com/migtools/crane/actions/runs/45211226860) | 11-23 15:58:38 | issue_comment | skipped | No agent; PR #885 |
| [45211218756](https://github.com/migtools/crane/actions/runs/45211218756) | 11-23 15:58:35 | pull_request | skipped | No agent; PR #885 |
| [45210422005](https://github.com/migtools/crane/actions/runs/45210422005) | 11-23 15:54:18 | issue_comment | skipped | No agent; issue #822 |
| [45210141599](https://github.com/migtools/crane/actions/runs/45210141599) | 11-23 15:52:46 | issues | success | No agent; issue #822 |
| [45210107091](https://github.com/migtools/crane/actions/runs/45210107091) | 11-23 15:52:34 | issue_comment | success | Code; issue #822 |
| [45209420521](https://github.com/migtools/crane/actions/runs/45209420521) | 11-23 15:48:52 | issue_comment | skipped | No agent; PR #885 |
| [45209275455](https://github.com/migtools/crane/actions/runs/45209275455) | 11-23 15:48:05 | issue_comment | skipped | No agent; issue #822 |
| [45209270126](https://github.com/migtools/crane/actions/runs/45209270126) | 11-23 15:48:04 | issues | success | No agent; issue #822 |
| [45209090734](https://github.com/migtools/crane/actions/runs/45209090734) | 11-23 15:47:06 | issue_comment | success | Review; PR #885 |
| [45208764313](https://github.com/migtools/crane/actions/runs/45208764313) | 11-23 15:45:23 | issue_comment | skipped | No agent; issue #822 |
| [45208453175](https://github.com/migtools/crane/actions/runs/45208453175) | 11-23 15:43:45 | issue_comment | success | Triage; issue #822 |
| [45205238099](https://github.com/migtools/crane/actions/runs/45205238099) | 11-23 15:26:22 | issue_comment | skipped | No agent; issue #1157 |
| [45205232712](https://github.com/migtools/crane/actions/runs/45205232712) | 11-23 15:26:20 | issues | success | No agent; issue #1157 |
| [45204880836](https://github.com/migtools/crane/actions/runs/45204880836) | 11-23 15:24:31 | issue_comment | skipped | No agent; issue #1157 |
| [45204552514](https://github.com/migtools/crane/actions/runs/45204552514) | 11-23 15:22:47 | issues | success | Triage; issue #1157 |
| [45203045169](https://github.com/migtools/crane/actions/runs/45203045169) | 11-23 15:14:46 | issue_comment | skipped | No agent; issue #1157 |
| [45203036466](https://github.com/migtools/crane/actions/runs/45203036466) | 11-23 15:14:43 | issues | success | No agent; issue #1157 |
| [45202591004](https://github.com/migtools/crane/actions/runs/45202591004) | 11-23 15:12:22 | issue_comment | skipped | No agent; issue #1157 |
| [45202357811](https://github.com/migtools/crane/actions/runs/45202357811) | 11-23 15:11:09 | issues | success | Triage; issue #1157 |
| [45192043477](https://github.com/migtools/crane/actions/runs/45192043477) | 11-23 14:14:23 | pull_request | skipped | No agent; installation PR |
| [44768649229](https://github.com/migtools/crane/actions/runs/44768649229) | 11-20 15:58:39 | pull_request | skipped | No agent; installation PR |
| [44766111455](https://github.com/migtools/crane/actions/runs/44766111455) | 11-20 15:43:20 | pull_request_review | success | No agent; installation PR |
| [44766102874](https://github.com/migtools/crane/actions/runs/44766102874) | 11-20 15:43:17 | pull_request_review | success | No agent; installation PR |
| [44766051933](https://github.com/migtools/crane/actions/runs/44766051933) | 11-20 15:43:00 | pull_request_review | success | No agent; installation PR |
| [44765713406](https://github.com/migtools/crane/actions/runs/44765713406) | 11-20 15:40:57 | pull_request_review | success | No agent; installation PR |
| [44765453106](https://github.com/migtools/crane/actions/runs/44765453106) | 11-20 15:39:25 | pull_request_review | success | No agent; installation PR |
| [44764193252](https://github.com/migtools/crane/actions/runs/44764193252) | 11-20 15:31:54 | pull_request | skipped | No agent; installation PR |
| [44722047298](https://github.com/migtools/crane/actions/runs/44722047298) | 11-20 10:46:27 | pull_request_review | success | No agent; installation PR |
| [44713806281](https://github.com/migtools/crane/actions/runs/44713806281) | 11-20 09:48:20 | pull_request | skipped | No agent; installation PR |
| [44711556509](https://github.com/migtools/crane/actions/runs/44711556509) | 11-20 09:32:15 | pull_request | skipped | No agent; installation PR |
| [44710495481](https://github.com/migtools/crane/actions/runs/44710495481) | 11-20 09:24:48 | pull_request_review | success | No agent; installation PR |
| [44709898847](https://github.com/migtools/crane/actions/runs/44709898847) | 11-20 09:20:36 | pull_request_review | success | No agent; installation PR |
| [44709634731](https://github.com/migtools/crane/actions/runs/44709634731) | 11-20 09:18:44 | pull_request | skipped | No agent; installation PR |
| [44706804846](https://github.com/migtools/crane/actions/runs/44706804846) | 11-20 08:58:36 | pull_request_review | success | No agent; installation PR |
| [44705966061](https://github.com/migtools/crane/actions/runs/44705966061) | 11-20 08:52:11 | pull_request | skipped | No agent; installation PR |

## Analysis

See [token use, repeated work, and configuration recommendations](FULLSEND_CRANE_TOKEN_ANALYSIS_2026-11-24.md).
