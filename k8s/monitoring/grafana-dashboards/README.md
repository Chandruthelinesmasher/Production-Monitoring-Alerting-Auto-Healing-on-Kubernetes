The kube-prometheus-stack chart installs Kubernetes and node dashboards by default.

There is no dashboard for the app itself in this repository yet. Its metrics can be
queried in Grafana under Explore, for example `http_requests_total{namespace="app"}`.

Optional import: dashboard ID 1860 (Node Exporter Full, host-level metrics).
