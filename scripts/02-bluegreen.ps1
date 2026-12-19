# Demostración BLUE-GREEN paso a paso.
# Ver la versión activa:   kubectl port-forward svc/demo-bluegreen-active  -n bluegreen 8081:80  (http://localhost:8081)
# Ver la versión preview:  kubectl port-forward svc/demo-bluegreen-preview -n bluegreen 8082:80  (http://localhost:8082)

$root = Split-Path $PSScriptRoot -Parent
function Wait-Enter($msg) { Write-Host "`n>>> $msg" -ForegroundColor Yellow; Read-Host "Presiona Enter para continuar" | Out-Null }

Write-Host "== PASO 1: Desplegar v1 (blue) ==" -ForegroundColor Cyan
kubectl apply -f "$root\bluegreen\service.yaml"
kubectl apply -f "$root\bluegreen\rollout.yaml"
Start-Sleep 20
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Wait-Enter "CAPTURA BG-1: v1 activa (3 pods blue, active)"

Write-Host "== PASO 2: Liberar v2 (green) - queda en PREVIEW, sin tráfico de producción ==" -ForegroundColor Cyan
kubectl argo rollouts set image demo-bluegreen -n bluegreen demo=argoproj/rollouts-demo:green
Start-Sleep 20
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Wait-Enter "CAPTURA BG-2: Paused - v1 'active', v2 'preview'. Compara localhost:8081 (azul) vs 8082 (verde)"

Write-Host "== PASO 3: Promoción MANUAL - el active pasa a v2 ==" -ForegroundColor Cyan
kubectl argo rollouts promote demo-bluegreen -n bluegreen
Start-Sleep 15
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Wait-Enter "CAPTURA BG-3: v2 active (verde en localhost:8081), v1 en espera de scale-down"

Write-Host "== PASO 4: ROLLBACK - volver a v1 ==" -ForegroundColor Cyan
kubectl argo rollouts undo demo-bluegreen -n bluegreen
Start-Sleep 20
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Write-Host "v1 queda en preview; se promueve para que vuelva a ser la activa:"
kubectl argo rollouts promote demo-bluegreen -n bluegreen
Start-Sleep 15
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Wait-Enter "CAPTURA BG-4: v1 (blue) activa otra vez"
