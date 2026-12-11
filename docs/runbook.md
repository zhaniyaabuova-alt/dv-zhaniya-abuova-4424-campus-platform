# Runbook: deploy, release, rollback

| What | How |
|---|---|
| Deploy a change | PR → checks green → merge → workflow `cd` builds `<sha>` and deploys |
| Release | `git tag v1.0.0 && git push origin v1.0.0` (or `gh release create v1.0.0`) → workflow `release` → approve `prod` |
| Roll back (workflow) | Actions → `rollback` → Run workflow → `image_tag` = `v0.2.0` → approve |
| Roll back (command) | `kubectl -n dv-zhaniya-abuova-4424 rollout undo deploy/dv-zhaniya-abuova-4424-app` |
| History | `kubectl -n dv-zhaniya-abuova-4424 rollout history deploy/dv-zhaniya-abuova-4424-app` |
| After a lab restart | `ssh` to the node → `cd /opt/campus && ops/healthcheck.sh`; if ImagePullBackOff: `ops/deploy.sh <tag>` |
