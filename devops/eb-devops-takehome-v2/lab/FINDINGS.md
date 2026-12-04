# Findings — Part 4 debug lab

I investigated the broken chart by checking the Kubernetes resources, their configuration and the events reported by the cluster. I focused on finding the reason behind each problem instead of changing things just to make the errors disappear.

---

## Defect 1

**Symptom:**

The gateway was not able to communicate with the backend. The backend service was present, but the address configured in the gateway did not point to the correct namespace.

**Cause:**

The gateway was using `backend.default.svc`. The application is deployed in the `debug-lab` namespace, so Kubernetes service discovery was looking in the wrong namespace.

**Fix:**

I changed the backend URL to `http://backend.debug-lab.svc:8080`. This points the gateway to the backend service in the namespace where it is deployed.

**How I found it:**

I checked the gateway deployment and its environment variables using `kubectl describe`. Then I checked the backend service and its namespace. Comparing the service location with the URL configured in the gateway helped me find the mismatch.

----------------------------------------------------------------------------------------------------------------------------------

## Defect 2

**Symptom:**

The metrics workload was not behaving as a metrics service should. Its application configuration did not match the purpose of the workload.

**Cause:**

The `APP_MODE` value in the metrics configuration was set to `api` instead of `metrics`.

**Fix:**

I changed `APP_MODE` to `metrics` and kept the application name as `metrics`. This makes the container start with the correct application mode.

**How I found it:**

I checked the metrics deployment configuration and compared its environment variables with the other workloads. The incorrect application mode stood out. I would also check the pod logs and readiness status to confirm the effect of the change.

----------------------------------------------------------------------------------------------------------------------------------


## Defect 3

**Symptom:**

The metrics pod could not be scheduled or admitted correctly because its CPU settings were higher than the limit allowed in the namespace.

**Cause:**

The metrics container was configured with a CPU request of `2` and a CPU limit of `4`, while the namespace LimitRange allows a maximum of `1` CPU for a container.

**Fix:**

I reduced the CPU request to `500m` and the CPU limit to `1`. This keeps the workload within the namespace limits without changing the cluster configuration.

**How I found it:**

I checked the pod and ReplicaSet events to see why the container was not being created. I then compared the resource values in the chart with the LimitRange configured in the namespace. That showed that the CPU limit was too high.

----------------------------------------------------------------------------------------------------------------------------------

## Defect 4

**Symptom:**

The migration Job was not able to create a valid pod because the restart policy in its pod template was not supported for a Kubernetes Job.

**Cause:**

The Job was configured with `restartPolicy: Always`. Kubernetes Jobs allow `Never` or `OnFailure`, because the Job controller needs to know when a task has completed or failed.

**Fix:**

I changed the restart policy to `Never`. The Job controller can now handle retries using its `backoffLimit` setting.

**How I found it:**

I checked the migration Job manifest and the error reported by Kubernetes. I compared the restart policy with the supported values for Job pod templates and found that `Always` was incorrect.

----------------------------------------------------------------------------------------------------------------------------------

## Defect 5

**Symptom:**

The reporter workload did not have the expected permission to read pods in the namespace.

**Cause:**

The RoleBinding was granting the permissions to the `default` ServiceAccount instead of the `reporter` ServiceAccount used by the reporter workload.

**Fix:**

I updated the RoleBinding subject to use the `reporter` ServiceAccount in the `debug-lab` namespace. I kept the permissions limited to the required pod operations.

**How I found it:**

I checked the reporter Deployment to see which ServiceAccount it was using. Then I inspected the Role and RoleBinding. The ServiceAccount name in the RoleBinding did not match the one used by the reporter. I would confirm the permission using `kubectl auth can-i`.

----------------------------------------------------------------------------------------------------------------------------------

## Defect 6

**Symptom:**

The worker workload was not being created correctly. The chart contained resource definitions that belonged to the reporter instead of the worker.

**Cause:**

The worker template had incorrect resource names, labels, selectors and values references. It was effectively defining reporter resources again rather than creating a separate worker Deployment.

**Fix:**

I corrected the template so that the Deployment, pod labels, selector and container name all refer to the worker. I also changed the values references to use the worker configuration.

**How I found it:**

I rendered the Helm chart and checked the generated Kubernetes resources. I compared the worker template with the reporter template and noticed that the resource names and labels had been copied incorrectly. I then checked the deployments in the namespace to confirm whether the worker was present.


## Anything I could not finish

I would rather mention a check that still needs to be done than claim that it is fixed without evidence. After applying the changes, I would run the verification script again and check the pod status, Job status, service connectivity and Kubernetes events.

If any check still failed, I would investigate that specific failure, check the logs and events, and make another change only after understanding the reason.
