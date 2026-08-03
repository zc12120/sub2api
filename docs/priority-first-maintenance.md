# Priority-first sticky-session maintenance

`priority-first-sticky` is the deployment branch for this fork. It changes the
OpenAI legacy scheduler to use account priority as a hard first-order rule:

1. Filter unavailable, unsupported, rate-limited, runtime-blocked, or fully
   occupied accounts.
2. Select the lowest numerical account priority.
3. Prefer a sticky account only inside that priority bucket.
4. Use upstream rate, load, and LRU as later tie-breakers.

This fork intentionally has no custom GitHub Actions for image publishing or
upstream synchronization. Future upgrades are manual: start from the chosen
upstream release, reapply this small scheduler patch, run the tests, and build
and publish a replacement image only when you choose to do so.

Do not use the 1Panel application's official update button for this service:
it replaces the custom image with an unpatched upstream image. After manually
building and publishing a replacement priority-first image, update the VPS
through this maintenance command:

```sh
/usr/local/sbin/update-sub2api-priority-first
```

The VPS command is installed from `deploy/priority-first-update.sh`. It pulls
the custom image, recreates only the Sub2API container, verifies `/health`, and
restores the prior image automatically if the health check fails.
