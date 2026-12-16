# Kopia indirect transfer workspace

This workspace contains the proof of concept for using Kopia in indirect `crane transfer-pvc`. See [migtools/crane#1188](https://github.com/migtools/crane/issues/1188) for the experiment, results, and scenarios to compare with rclone. Direct transfers continue to use rsync.

| Path | Contents |
| --- | --- |
| `crane/` | Crane CLI and MinIO E2E tests ([PoC branch](https://github.com/aufi/crane/tree/indirect-kopia)) |
| `rsync-transfer/` | Transfer image, with Kopia added on the [PoC branch](https://github.com/aufi/rsync-transfer/tree/indirect-kopia) |
| `crane-lib/`, `pvc-transfer/` | Local clones for reference |
| `bin/crane` | Locally built Crane executable |

The root `.gitignore` excludes the clones, generated binaries, audit logs, and the local `kopia.json` credentials file.

## Run the local binary

From the workspace root:

```sh
./bin/crane transfer-pvc --help
```

Example indirect transfer using an existing S3-compatible bucket and local credentials:

```sh
./bin/crane transfer-pvc \
  --source-context source --destination-context target \
  --pvc-name data --pvc-namespace source-ns:target-ns \
  --cloud-storage s3://my-bucket/migration \
  --kopia-config-file ./kopia.json
```

The default indirect mover is `docker.io/kopia/kopia:0.23.1`. See the [transfer-pvc reference](https://github.com/aufi/crane/blob/indirect-kopia/docs/commands/transfer-pvc.md) for credentials, split transfers, and incremental uploads. Restore replaces matching files and removes target entries absent from the snapshot.

## Rebuild

From the workspace root, build the CLI from the checked-out `crane` clone and place the executable outside that clone:

```sh
mkdir -p bin
(cd crane && go build -o ../bin/crane .)
```
