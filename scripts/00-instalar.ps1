# Instala el controlador de Argo Rollouts en el cluster y el plugin de kubectl.
# Requisitos previos: Docker Desktop (con Kubernetes activado) o minikube, y kubectl.

Write-Host "== 1. Verificando conexión al cluster ==" -ForegroundColor Cyan
kubectl cluster-info
if (-not $?) { Write-Error "No hay cluster disponible. Activa Kubernetes en Docker Desktop o ejecuta 'minikube start'."; exit 1 }

Write-Host "== 2. Instalando el controlador de Argo Rollouts ==" -ForegroundColor Cyan
kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
# --server-side: los CRDs de Argo Rollouts superan el límite de anotaciones del apply normal
kubectl apply --server-side -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml
kubectl -n argo-rollouts rollout status deployment/argo-rollouts --timeout=180s

Write-Host "== 3. Instalando el plugin kubectl-argo-rollouts ==" -ForegroundColor Cyan
$bin = Join-Path $HOME "bin"
New-Item -ItemType Directory -Force $bin | Out-Null
$exe = Join-Path $bin "kubectl-argo-rollouts.exe"
if (-not (Test-Path $exe)) {
    Invoke-WebRequest -Uri "https://github.com/argoproj/argo-rollouts/releases/latest/download/kubectl-argo-rollouts-windows-amd64" -OutFile $exe
}
if (-not ($env:Path -split ';' -contains $bin)) {
    $env:Path = "$bin;$env:Path"
    [Environment]::SetEnvironmentVariable("Path", "$bin;" + [Environment]::GetEnvironmentVariable("Path", "User"), "User")
}
kubectl argo rollouts version

Write-Host "Listo. Captura de pantalla sugerida: salida de 'kubectl get pods -n argo-rollouts'" -ForegroundColor Green
kubectl get pods -n argo-rollouts
