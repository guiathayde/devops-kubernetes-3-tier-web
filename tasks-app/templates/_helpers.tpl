{{/*
Nome base do chart (respeita nameOverride).
*/}}
{{- define "tasks-app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Nome totalmente qualificado (prefixado pelo nome do release).
*/}}
{{- define "tasks-app.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Nome + versão do chart (para o label helm.sh/chart).
*/}}
{{- define "tasks-app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Labels comuns a todos os recursos.
*/}}
{{- define "tasks-app.labels" -}}
helm.sh/chart: {{ include "tasks-app.chart" . }}
app.kubernetes.io/name: {{ include "tasks-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: {{ include "tasks-app.name" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
{{- end }}

{{/*
Nomes dos componentes (derivados do fullname).
*/}}
{{- define "tasks-app.frontend.fullname" -}}{{ printf "%s-frontend" (include "tasks-app.fullname" .) }}{{- end }}
{{- define "tasks-app.backend.fullname"  -}}{{ printf "%s-backend"  (include "tasks-app.fullname" .) }}{{- end }}
{{- define "tasks-app.db.fullname"       -}}{{ printf "%s-db"       (include "tasks-app.fullname" .) }}{{- end }}

{{/*
Nome do Secret com as credenciais do banco.
*/}}
{{- define "tasks-app.secretName" -}}{{ printf "%s-db-credentials" (include "tasks-app.fullname" .) }}{{- end }}
