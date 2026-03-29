{{/*
Expand the name of the chart.
*/}}
{{- define "lattice-suite.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "lattice-suite.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Create chart label.
*/}}
{{- define "lattice-suite.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels.
*/}}
{{- define "lattice-suite.labels" -}}
helm.sh/chart: {{ include "lattice-suite.chart" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}

{{/*
Selector labels for a component.
Usage: {{ include "lattice-suite.selectorLabels" (dict "component" "proxy" "root" .) }}
*/}}
{{- define "lattice-suite.selectorLabels" -}}
app.kubernetes.io/name: {{ include "lattice-suite.name" .root }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{/*
Service account name.
*/}}
{{- define "lattice-suite.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "lattice-suite.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Image reference for a component.
Usage: {{ include "lattice-suite.image" (dict "component" .Values.proxy "root" .) }}
*/}}
{{- define "lattice-suite.image" -}}
{{- printf "%s/%s:%s" .root.Values.global.imageRegistry .component.image.repository .component.image.tag }}
{{- end }}
