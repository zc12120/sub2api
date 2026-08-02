# Priority-first sticky-session maintenance

`priority-first-sticky` is the deployment branch for this fork. It changes the
OpenAI legacy scheduler to use account priority as a hard first-order rule:

1. Filter unavailable, unsupported, rate-limited, runtime-blocked, or fully
   occupied accounts.
2. Select the lowest numerical account priority.
3. Prefer a sticky account only inside that priority bucket.
4. Use upstream rate, load, and LRU as later tie-breakers.

The `build-priority-first.yml` workflow tests this behavior and publishes the
custom image. `sync-priority-first.yml` checks upstream weekly, rebases the
small patch onto a newer release, tests it, and publishes only when the rebase
and tests pass. A merge conflict or failed test stops the update before an
image is published.

Do not use the 1Panel application's official update button for this service:
it replaces the custom image with an unpatched upstream image. Update the
custom image through the VPS maintenance command instead:

```sh
/usr/local/sbin/update-sub2api-priority-first
```

The VPS command is installed from `deploy/priority-first-update.sh`. It pulls
the custom image, recreates only the Sub2API container, verifies `/health`, and
restores the prior image automatically if the health check fails.
