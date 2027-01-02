{{- define "app.name" -}}
{{- .Release.Name -}}
{{- end -}}

{{- define "app.labels" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
app.kubernetes.io/part-of: kdt6-weact
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
DB 접속 정보 Secret 이름. 시크릿(db.secretName)을 바꾸면 이름도 바뀌어서
파드가 롤링 업데이트되고, 새 파드는 새 Secret 이 생긴 다음에 뜬다
*/}}
{{- define "app.dbSecret" -}}
{{- $key := required "db.secretName 이 비어 있다" .Values.db.secretName -}}
{{ include "app.name" . }}-db-{{ $key | sha256sum | trunc 8 }}
{{- end -}}

{{/*
secretEnv 로 만드는 Secret 이름. 내용을 바꾸면 이름도 바뀌어서 파드가 롤링 업데이트된다
*/}}
{{- define "app.envSecret" -}}
{{ include "app.name" . }}-env-{{ .Values.secretEnv | toJson | sha256sum | trunc 8 }}
{{- end -}}

{{- define "app.selector" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
{{- end -}}
