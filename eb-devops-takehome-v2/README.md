What is included

broken-chart/values.yaml: corrected values for gateway DNS, metrics mode and metrics CPU resources.
broken-chart/templates/migrate-job.yaml: valid Job restart policy.
broken-chart/templates/rbac.yaml: RoleBinding targets the reporter ServiceAccount.
broken-chart/templates/worker.yaml: actual worker Deployment rather than a duplicate reporter Deployment.
FINDINGS.md: six root-cause write-ups with places to paste real observed output.
ANSWERS.md: Part 5 migration strategy.
Apply the files
Copy the corrected values.yaml into the chart root and the template files into broken-chart/templates/. Keep Chart.yaml, _helpers.tpl, and the other supplied templates. Do not change cluster-state/, the image repository, or image tag.

From the lab/ directory, start recording before investigating:

script -q part4-session.log
cd lab
./scenario.sh up
kubectl -n debug-lab get pods -o wide
kubectl -n debug-lab get deploy,svc,job
kubectl -n debug-lab get events --sort-by=.lastTimestamp
./scenario.sh verify
If scenario.sh is already in lab/, run those commands from that directory. Finish the recording with exit (or Ctrl-D), then commit it with your findings.

Validate and iterate

helm lint ./broken-chart
helm template debug-lab ./broken-chart -n debug-lab
./scenario.sh up
./scenario.sh verify

For failures, inspect the specific workload:

kubectl -n debug-lab describe pod <pod-name>
kubectl -n debug-lab logs <pod-name> --all-containers
kubectl -n debug-lab get events --sort-by=.lastTimestamp
kubectl -n debug-lab get endpoints
kubectl auth can-i list pods -n debug-lab --as=system:serviceaccount:debug-lab:reporter

in this Assignment, I have used an AI tool (Claude, Chatgpt) to help me write and prepare the scripts, but the work and final output have been reviewed and understood by me.
