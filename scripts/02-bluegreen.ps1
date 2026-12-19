# Demostración BLUE-GREEN paso a paso.
# Ver la versión activa (producción): http://localhost:8081
# Ver la versión preview:             http://localhost:8082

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
# Si v1 aún no se había eliminado (scaleDownDelaySeconds: 60), Argo la reactiva al instante.
# Si ya pasó ese tiempo, v1 se recrea en preview y queda en pausa: hay que promoverla.
$phase = kubectl get rollout demo-bluegreen -n bluegreen -o jsonpath='{.status.phase}'
if ($phase -eq 'Paused') {
    Write-Host "v1 quedó en preview; se promueve para que vuelva a ser la activa:"
    kubectl argo rollouts promote demo-bluegreen -n bluegreen
    Start-Sleep 15
} else {
    Write-Host "Rollback inmediato: v1 seguía disponible y volvió a ser la activa."
}
kubectl argo rollouts get rollout demo-bluegreen -n bluegreen
Wait-Enter "CAPTURA BG-4: v1 (blue) activa otra vez"
