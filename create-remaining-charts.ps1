# Script to create remaining Helm sub-charts
# This creates charts for: sos-service, dispatch-service, notification-service, analytics-service

$services = @(
    @{name="sos-service"; port=8002; description="HELEP SOS Service - Emergency Trigger and Management"},
    @{name="dispatch-service"; port=8003; description="HELEP Dispatch Service - Responder Matching and Assignment"},
    @{name="notification-service"; port=8004; description="HELEP Notification Service - SMS and Push Notifications"},
    @{name="analytics-service"; port=8005; description="HELEP Analytics Service - Statistics and Reporting"}
)

foreach ($svc in $services) {
    $serviceName = $svc.name
    $port = $svc.port
    $desc = $svc.description
    
    Write-Host "Creating $serviceName..." -ForegroundColor Green
    
    # Chart.yaml
    @"
apiVersion: v2
name: $serviceName
description: $desc
type: application
version: 1.0.0
appVersion: "1.0.0"
"@ | Out-File -FilePath "helm\helep\charts\$serviceName\Chart.yaml" -Encoding UTF8
    
    # values.yaml
    @"
# Default values for $serviceName
replicaCount: 2

image:
  repository: helep-$serviceName
  tag: latest

service:
  port: $port
  type: ClusterIP

dbPath: "/data/$serviceName.db"
"@ | Out-File -FilePath "helm\helep\charts\$serviceName\values.yaml" -Encoding UTF8
    
    # Copy templates from user-service and replace names
    $templates = @("_helpers.tpl", "deployment.yaml", "service.yaml", "pvc.yaml", "hpa.yaml")
    
    foreach ($template in $templates) {
        $content = Get-Content "helm\helep\charts\user-service\templates\$template" -Raw
        $content = $content -replace "user-service", $serviceName
        $content | Out-File -FilePath "helm\helep\charts\$serviceName\templates\$template" -Encoding UTF8
    }
    
    Write-Host "✅ $serviceName created" -ForegroundColor Green
}

Write-Host "`n🎉 All Helm sub-charts created successfully!" -ForegroundColor Cyan
