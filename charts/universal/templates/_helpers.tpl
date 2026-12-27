{{- define "universal.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "universal.fullname" -}}
{{- $name := include "universal.name" . -}}
{{- if .Values.fullnameOverride -}}
  {{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else if contains $name .Release.Name -}}
  {{- .Release.Name -}}
{{- else -}}
  {{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "universal.selectorLabels" -}}
app.kubernetes.io/name: {{ include "universal.name" . | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end -}}

{{- define "universal.labels" -}}
{{ include "universal.selectorLabels" . }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
{{- end -}}

{{- define "universal.metadata" -}}
{{- $defaults := dict "name" (include "universal.fullname" .root) "labels" (include "universal.labels" .root | fromYaml) -}}
{{- mustMergeOverwrite $defaults .metadata | toYaml -}}
{{- end -}}
