# Demostración CANARY paso a paso. Ejecuta cada bloque y toma la captura indicada.
# Tip: en otra terminal deja corriendo:
#   kubectl argo rollouts get rollout demo-canary -n canary --watch
# y en otra el dashboard:  kubectl argo rollouts dashboard   (http://localhost:3100)
# y para ver la app:        kubectl port-forward svc/demo-canary -n canary 8080:80   (http://localhost:8080)

$root = Split-Path $PSScriptRoot -Parent
function Wait-Enter($msg) { Write-Host "`n>>> $msg" -ForegroundColor Yellow; Read-Host "Presiona Enter para continuar" | Out-Null }

Write-Host "== PASO 1: Desplegar v1 (imagen blue) ==" -ForegroundColor Cyan
kubectl apply -f "$root\canary\service.yaml"
kubectl apply -f "$root\canary\rollout.yaml"
Start-Sleep 20
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 1: v1 desplegada (5 pods blue, Status Healthy)"

Write-Host "== PASO 2: Liberar v2 (imagen yellow) -> 20% ==" -ForegroundColor Cyan
kubectl argo rollouts set image demo-canary -n canary demo=argoproj/rollouts-demo:yellow
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 2: SetWeight 20%, Status Paused (1 pod yellow / 4 blue)"

Write-Host "== PASO 3: Promoción MANUAL -> 40% (luego pausa de 5 min) ==" -ForegroundColor Cyan
kubectl argo rollouts promote demo-canary -n canary
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 3: SetWeight 40%, pausa con duración (5m)"

Write-Host "== PASO 4: Promoción manual anticipada -> 60% ==" -ForegroundColor Cyan
kubectl argo rollouts promote demo-canary -n canary
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 4: SetWeight 60%"

Write-Host "== PASO 5: Promoción manual -> 80% ==" -ForegroundColor Cyan
kubectl argo rollouts promote demo-canary -n canary
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 5: SetWeight 80%, pausa indefinida"

Write-Host "== PASO 6: Promoción final -> 100% ==" -ForegroundColor Cyan
kubectl argo rollouts promote demo-canary -n canary
Start-Sleep 25
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 6: v2 al 100% (5 pods yellow), Healthy"

Write-Host "== PASO 7: Simular un PROBLEMA: v3 defectuosa (bad-red devuelve errores HTTP 500) ==" -ForegroundColor Cyan
kubectl argo rollouts set image demo-canary -n canary demo=argoproj/rollouts-demo:bad-red
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 7: v3 al 20% - en http://localhost:8080 se ven errores (cuadros rojos)"

Write-Host "== PASO 8: ROLLBACK con abort (el tráfico vuelve 100% a la versión estable) ==" -ForegroundColor Cyan
kubectl argo rollouts abort demo-canary -n canary
Start-Sleep 15
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 8: Status Degraded / RolloutAborted, 100% en versión estable (yellow)"

Write-Host "== PASO 9: Revertir la especificación a la revisión estable (undo) ==" -ForegroundColor Cyan
kubectl argo rollouts undo demo-canary -n canary
Start-Sleep 20
kubectl argo rollouts get rollout demo-canary -n canary
Wait-Enter "CAPTURA 9: Healthy otra vez con la imagen yellow"

Write-Host "== PASO 10 (opcional): Rollback a v1 aunque v2 ya esté al 100% ==" -ForegroundColor Cyan
kubectl get replicasets -n canary -L rollouts-pod-template-hash
kubectl argo rollouts undo demo-canary -n canary --to-revision=1
Write-Host "La vuelta a v1 también pasa por los pasos canary (20%, pausa...). Usa 'promote --full' para saltarlos:"
Write-Host "  kubectl argo rollouts promote demo-canary -n canary --full"
