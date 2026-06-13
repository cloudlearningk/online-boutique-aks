{{/*
Common labels applied to every resource.
Usage: include "online-boutique.labels" (dict "name" $name "ctx" $)
*/}}
{{- define "online-boutique.labels" -}}
app: {{ .name }}
app.kubernetes.io/name: {{ .name }}
app.kubernetes.io/part-of: online-boutique
helm.sh/chart: {{ .ctx.Chart.Name }}-{{ .ctx.Chart.Version }}
app.kubernetes.io/managed-by: {{ .ctx.Release.Service }}
{{- end }}
