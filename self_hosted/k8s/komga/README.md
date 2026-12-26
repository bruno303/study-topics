# Komga on the K3s cluster

One Komga deployment on the single-node K3s cluster, serving a comic library over the internal hostname `komga.internal.bsoapp.net`.

## Library and storage

The library is a read-only hostPath mount from `/home/bruno/komga/library` (local disk, no backup by design) to `/data` in the pod. The directory must exist on the host before the pod starts because the volume uses `type: Directory`. It holds 45 numbered series folders with 194 CBR files sorted by reading order. The originals live outside the cluster and are kept when copying files to the library.

Komga config (SQLite + settings) persists on `/k3s-volumes/komga/config` through `komga-config-pv` / `komga-config-pvc` (1Gi `local-path` PV with Retain, same pattern as Jellyfin/PDFding). There is no backup of this directory or the library; a lost config only means recreating the admin user and library.

The container runs as UID/GID 1000 and uses a root BusyBox init container that chowns `/config` and drops every capability except `CHOWN`. Image is `gotson/komga:1.30.3`, listening on port 25600.

## Resources

Requests: 100m CPU, 512Mi memory. Limits: 1 CPU, 1536Mi memory. `JAVA_TOOL_OPTIONS=-Xmx1g` caps the JVM heap because the host has 12 GiB total. During the first library scan the pod used close to its CPU limit and about 1.2Gi of memory; this is expected for the initial import of 194 archives.

Startup, readiness and liveness probes hit `/actuator/health` on the `http` port.

## Access

The service is ClusterIP on port 80 and the ingress routes `komga.internal.bsoapp.net` through Traefik's `web` entrypoint. The host Caddy wildcard proxy for `*.internal.bsoapp.net` terminates HTTPS and forwards to Traefik, so the app is reachable at:

    https://komga.internal.bsoapp.net

There is no Cloudflare Tunnel public hostname for it.

## First setup

Create the admin account on the first visit. Add a library with root folder `/data`, enable the Comic Book archives extension (`cbr`), then run a scan. The initial scan of 194 archives took about three minutes. Komga logs a non-fatal `CrcErrorException` while analyzing an extra image in one archive; the book itself is still imported.

## GitOps

The Argo CD Application lives in `k8s/argo/apps/komga.yaml` and is picked up by the root apps Application after this manifest is merged. The resources were applied manually first for validation; the automated sync then adopts existing objects.

For a quick check without the ingress:

    kubectl -n production rollout status deployment/komga
    kubectl -n production port-forward svc/komga 25600:80
