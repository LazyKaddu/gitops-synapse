{{- define "common.externalsecret" -}}
{{- if and (ne (.Values.enabled | toString) "false") .Values.externalSecret .Values.externalSecret.enabled }}
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: {{ include "common.fullname" . }}-external-secret
  labels:
    {{- include "common.labels" . | nindent 4 }}
spec:
  refreshInterval: {{ .Values.externalSecret.refreshInterval | default "1h" }}
  {{- $storeRef := default dict .Values.externalSecret.secretStoreRef }}
  {{- $globalES := default dict (and .Values.global .Values.global.externalSecrets) }}
  secretStoreRef:
    name: {{ $storeRef.name | default ($globalES.secretStoreName | default "cluster-secret-store") }}
    kind: {{ $storeRef.kind | default ($globalES.secretStoreKind | default "ClusterSecretStore") }}
  target:
    name: {{ include "common.fullname" . }}-secret
    creationPolicy: Owner
  data:
    {{- toYaml .Values.externalSecret.data | nindent 4 }}
{{- end }}
{{- end }}

