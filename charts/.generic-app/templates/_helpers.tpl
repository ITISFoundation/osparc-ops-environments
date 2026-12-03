{{- define "generic-app.name" -}}
{{- .Release.Name -}}
{{- end -}}

{{- define "generic-app.envSecretName" -}}
{{- printf "%s-env" (include "generic-app.name" . | trimSuffix "-") -}}
{{- end -}}

{{- define "generic-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "generic-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "generic-app.labels" -}}
app.kubernetes.io/name: {{ include "generic-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{- end -}}

{{- /*
Map entries (valueFrom) are rendered before plain values: Kubernetes expands
$(VAR) only from entries earlier in the list, and range sorts map keys.
*/ -}}
{{- define "generic-app.containerEnv" -}}
{{- range $name, $v := .Values.env }}
{{- if kindIs "map" $v }}
- name: {{ $name }}
  {{- toYaml $v | nindent 2 }}
{{- end }}
{{- end }}
{{- range $name, $v := .Values.env }}
{{- if not (or (kindIs "invalid" $v) (kindIs "map" $v)) }}
- name: {{ $name }}
  value: {{ $v | toString | quote }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "generic-app.podTemplate" -}}
metadata:
  labels:
    {{- include "generic-app.labels" . | nindent 4 }}
  {{- with .Values.secretEnv }}
  annotations:
    checksum/secret: {{ include (print $.Template.BasePath "/secret.yaml") $ | sha256sum }}
  {{- end }}
spec:
  automountServiceAccountToken: false
  # k8s injects <SERVICE>_PORT=tcp://<ip>:<port> for services in the namespace,
  # which clashes with the *_PORT env settings the services read
  enableServiceLinks: false
  {{- with .Values.podSecurityContext }}
  securityContext:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with .Values.nodeSelector }}
  nodeSelector:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with .Values.tolerations }}
  tolerations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with .Values.topologySpreadConstraints }}
  # constraints without a labelSelector select the pods of this release
  topologySpreadConstraints:
    {{- range . }}
    - {{- toYaml (merge (deepCopy .) (dict "labelSelector" (dict "matchLabels" (include "generic-app.selectorLabels" $ | fromYaml)))) | nindent 6 }}
    {{- end }}
  {{- end }}
  containers:
    - name: {{ include "generic-app.name" . }}
      image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
      imagePullPolicy: {{ .Values.image.pullPolicy }}
      {{- with .Values.command }}
      command:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.args }}
      args:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- if .Values.service.enabled }}
      ports:
        - name: http
          containerPort: {{ .Values.containerPort }}
          protocol: TCP
      {{- end }}
      {{- with .Values.containerSecurityContext }}
      securityContext:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- if .Values.secretEnv }}
      envFrom:
        - secretRef:
            name: {{ include "generic-app.envSecretName" . }}
      {{- end }}
      {{- with (include "generic-app.containerEnv" . | trim) }}
      env:
        {{- . | nindent 8 }}
      {{- end }}
      {{- with .Values.probes.startup }}
      startupProbe:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.probes.readiness }}
      readinessProbe:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.probes.liveness }}
      livenessProbe:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      resources:
        {{- toYaml .Values.resources | nindent 8 }}
      volumeMounts:
        - name: tmp
          mountPath: /tmp
        {{- with .Values.extraVolumeMounts }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
  volumes:
    - name: tmp
      emptyDir: {}
    {{- with .Values.extraVolumes }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
{{- end -}}
