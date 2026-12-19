# Despliegue progresivo con Argo Rollouts (Canary y Blue-Green)

Tarea individual: liberar nuevas versiones de una aplicación en Kubernetes sin afectar abruptamente a los usuarios, usando **Argo Rollouts** con las estrategias **Canary** y **Blue-Green**, promoción manual y rollback.

## Cumplimiento de las condiciones

| Condición | Dónde se cumple |
|---|---|
| Usar un recurso `Rollout` en lugar de `Deployment` | `canary/rollout.yaml`, `bluegreen/rollout.yaml` (`kind: Rollout`) |
| Estrategia Canary con incrementos de 20% | `setWeight: 20 → 40 → 60 → 80 → 100` con 5 réplicas (1 pod = 20%) |
| Pausas entre etapas | Un paso `pause` después de cada `setWeight` |
| Duración de pausa que permita validar manualmente | `pause: {duration: 5m}` en 40% y 60%; `pause: {}` (indefinida) en 20% y 80% |
| Imágenes diferenciadas v1 / v2 | v1 `argoproj/rollouts-demo:blue`, v2 `argoproj/rollouts-demo:yellow` (Blue-Green: `:green`) |
| Promoción manual | `kubectl argo rollouts promote` (Canary con pausas indefinidas; Blue-Green con `autoPromotionEnabled: false`) |
| Rollback | Se simula una versión defectuosa (`:bad-red`, devuelve HTTP 500) y se ejecuta `abort` + `undo` |

## Estructura

```
canary/      rollout.yaml + service.yaml (namespace canary)
bluegreen/   rollout.yaml + service.yaml (namespace bluegreen, servicios active y preview)
scripts/     00-instalar.ps1, 01-canary.ps1, 02-bluegreen.ps1, 99-limpiar.ps1
capturas/    imágenes de evidencia para el informe
INFORME.md   informe con las capturas
```

## Requisitos

- Un cluster de Kubernetes local: **Docker Desktop** con Kubernetes activado, o **minikube** (`minikube start`).
- `kubectl`.
- El controlador y el plugin de Argo Rollouts (los instala `scripts/00-instalar.ps1`).

## Ejecución

```powershell
.\scripts\00-instalar.ps1
.\scripts\01-canary.ps1
.\scripts\02-bluegreen.ps1
```

Mientras corren los scripts, abre en otras terminales:

```powershell
kubectl argo rollouts get rollout demo-canary -n canary --watch
kubectl argo rollouts dashboard        # http://localhost:3100
```

Los Services son de tipo `LoadBalancer`, que Docker Desktop publica en localhost:

- Canary: http://localhost:8080
- Blue-Green, producción (active): http://localhost:8081
- Blue-Green, preview: http://localhost:8082

> No uses `kubectl port-forward svc/...` para ver el Canary: se conecta a un solo pod y siempre muestra un único color, así que no se ve el reparto del tráfico.

La app `rollouts-demo` muestra una cuadrícula de colores: cada cuadro es una petición y su color indica qué versión respondió (azul = v1, amarillo = v2, rojo = error), por lo que se ve el reparto gradual del tráfico.

## Comandos clave

| Acción | Comando |
|---|---|
| Liberar nueva versión | `kubectl argo rollouts set image demo-canary -n canary demo=argoproj/rollouts-demo:yellow` |
| Ver estado | `kubectl argo rollouts get rollout demo-canary -n canary` |
| Promover un paso (manual) | `kubectl argo rollouts promote demo-canary -n canary` |
| Promover todo | `kubectl argo rollouts promote demo-canary -n canary --full` |
| Abortar (vuelve el tráfico al estable) | `kubectl argo rollouts abort demo-canary -n canary` |
| Rollback a la revisión anterior | `kubectl argo rollouts undo demo-canary -n canary` |
| Rollback a una revisión concreta | `kubectl argo rollouts undo demo-canary -n canary --to-revision=1` |
