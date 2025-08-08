# Sample Spark Application with spark-operator on k8s

This repo demonstrates a simple spark application deployment on Kubernetes with spark-operator.

## Requirements

- Docker
- Kubernetes
- Helm

## Build and Push Image

Run the following commands, substituting `<registry>` with your dockerhub account username (or other registry) and 
`<tag>` with whatever you deem appropriate.

```shell
docker build . -t <registry>/demo-spark:<tag>
docker push <registry>/demo-spark:<tag>
```

## Install spark-operator and Create ServiceAccount

NOTE: For this demo, we will be using the spark-operator version used in the FireAlarm project SDAP deployment (I have
my reasons!)

```shell
helm repo add --force-update spark-operator https://kubeflow.github.io/spark-operator
helm install spark-operator spark-operator/spark-operator \
    --namespace spark-operator \
    --create-namespace \
    --wait \
    --version 1.1.26
```

To run SparkApplications, we must first create a ServiceAccount, NOTE: we will also be using the default namespace.
If a suitable ServiceAccount already exists, we can skip this step and that can be used instead. Likewise, if a different 
namespace is desired, you can edit the `metadata.namespace` fields in the resources defined in the `sa.yaml` and `spark_app.yaml`
files.

```shell
kubectl apply -f sa.yaml
```

## Create SparkApplication

Now we can create the SparkApplication. 

NOTE: Make sure to update the `spec.image` field to reference the image pushed earlier in this guide. You can also tweak 
the driver/executor resource allocations and executor instance count if desired.

```shell
kubectl apply -f spark_app.yaml
```

We can monitor for the successful submission of the Spark app by running

```shell
kubectl get sparkapplication

# If a different namespace is used
kubectl get sparkapplication -n <namespace>
```

To avoid repeatedly issuing this command, you can use `watch`:

```shell
watch kubectl get sparkapplication

# If a different namespace is used
watch kubectl get sparkapplication -n <namespace>
```

Wait for the output table to look like so:

```
NAME         STATUS      ATTEMPTS   START                  FINISH       AGE
spark-test   SUBMITTED   1          2025-08-08T05:25:39Z   <no value>   5s
```

You can also check for pod creation with:

```shell
kubectl get pods

# If a different namespace is used
kubectl get pods -n <namespace>

# To monitor continuously 
watch kubectl get pods

# If a different namespace is used
watch kubectl get pods -n <namespace>
```

You should eventually see something like

```
NAME                               READY   STATUS              RESTARTS   AGE
pythonpi-fcd8549888247935-exec-1   0/1     ContainerCreating   0          2s
pythonpi-fcd8549888247935-exec-2   0/1     ContainerCreating   0          1s
spark-test-driver                  1/1     Running             0          13s
```

When the driver pod state is `Running`, you can follow the logs with 

```shell
kubectl logs -f spark-test-driver

# If a different namespace is used
kubectl logs -f -n <namespace> spark-test-driver
```

You should eventually see printed a log line like: "Pi is roughly 3.145120"

Example:

```
25/08/08 05:25:59 INFO TaskSchedulerImpl: Removed TaskSet 0.0, whose tasks have all completed, from pool
25/08/08 05:25:59 INFO DAGScheduler: ResultStage 0 (reduce at /usr/app/app.py:25) finished in 1.565 s
25/08/08 05:25:59 INFO DAGScheduler: Job 0 is finished. Cancelling potential speculative or zombie tasks for this job
25/08/08 05:25:59 INFO TaskSchedulerImpl: Killing all running tasks in stage 0: Stage finished
25/08/08 05:25:59 INFO DAGScheduler: Job 0 finished: reduce at /usr/app/app.py:25, took 1.664273 s
Pi is roughly 3.145120
25/08/08 05:25:59 INFO SparkUI: Stopped Spark web UI at http://spark-test-081bda9888244fb9-driver-svc.default.svc:4040
25/08/08 05:25:59 INFO KubernetesClusterSchedulerBackend: Shutting down all executors
25/08/08 05:25:59 INFO KubernetesClusterSchedulerBackend$KubernetesDriverEndpoint: Asking each executor to shut down
25/08/08 05:25:59 WARN ExecutorPodsWatchSnapshotSource: Kubernetes client has been closed.
25/08/08 05:25:59 INFO MapOutputTrackerMasterEndpoint: MapOutputTrackerMasterEndpoint stopped!
```

On exit, the spark pod and application should be marked as completed:

```
$ kubectl get pods
NAME                READY   STATUS      RESTARTS   AGE
spark-test-driver   0/1     Completed   0          18m

$ kubectl get sparkapplication
NAME         STATUS      ATTEMPTS   START                  FINISH                 AGE
spark-test   COMPLETED   1          2025-08-08T05:25:39Z   2025-08-08T05:26:00Z   18m
```

## Cleanup

To clean up the SparkApplication, run

```shell
kubectl delete -f spark_app.yaml
```

If you created a ServiceAccount with `sa.yaml`, you can clean it up with

```shell
kubectl delete -f sa.yaml
```
