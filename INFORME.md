# Informe: Despliegue progresivo con Argo Rollouts

**Alumno/a:** _(tu nombre)_
**Curso:** _(curso)_
**Fecha:** _(fecha)_
**Repositorio:** _(link de GitHub)_

---

## 1. Objetivo

Implementar un mecanismo de despliegue progresivo en Kubernetes con Argo Rollouts, usando las estrategias Canary y Blue-Green, para liberar una nueva versión sin afectar abruptamente a los usuarios. Se demuestra el aumento gradual de tráfico, la promoción manual y el rollback ante una versión con fallas.

## 2. Herramientas

- Kubernetes local (Docker Desktop / minikube)
- Argo Rollouts (controlador + plugin `kubectl argo rollouts`)
- Imágenes: `argoproj/rollouts-demo:blue` (v1), `:yellow` (v2 Canary), `:green` (v2 Blue-Green), `:bad-red` (versión defectuosa)

## 3. Instalación de Argo Rollouts

Se instala el controlador en el namespace `argo-rollouts` y el plugin de kubectl (`scripts/00-instalar.ps1`).

![Controlador instalado](capturas/00-instalacion.png)

## 4. Estrategia Canary

### 4.1 Configuración

Se usa un recurso `Rollout` (no `Deployment`) con 5 réplicas, de modo que cada pod representa el 20% del tráfico. Pasos configurados:

| Paso | Peso v2 | Pausa | Cómo avanza |
|---|---|---|---|
| 1 | 20% | indefinida | promoción manual |
| 2 | 40% | 5 minutos | automática al cumplirse o promoción manual |
| 3 | 60% | 5 minutos | automática al cumplirse o promoción manual |
| 4 | 80% | indefinida | promoción manual |
| 5 | 100% | — | fin |

Las pausas indefinidas obligan a un operador a validar y ejecutar `promote`. Las pausas de 5 minutos dan tiempo de revisar la aplicación antes de seguir.

```yaml
strategy:
  canary:
    steps:
      - setWeight: 20
      - pause: {}
      - setWeight: 40
      - pause: {duration: 5m}
      - setWeight: 60
      - pause: {duration: 5m}
      - setWeight: 80
      - pause: {}
```

### 4.2 Despliegue de v1

![v1 desplegada](capturas/01-canary-v1.png)

### 4.3 Liberación de v2 al 20%

`kubectl argo rollouts set image demo-canary -n canary demo=argoproj/rollouts-demo:yellow`

![Canary 20%](capturas/02-canary-20.png)

### 4.4 Promoción manual: 40%, 60%, 80%

`kubectl argo rollouts promote demo-canary -n canary`

![Canary 40%](capturas/03-canary-40.png)
![Canary 60%](capturas/04-canary-60.png)
![Canary 80%](capturas/05-canary-80.png)

### 4.5 v2 al 100%

![Canary 100%](capturas/06-canary-100.png)

### 4.6 Simulación de un problema y rollback

Se libera una v3 defectuosa (`bad-red`) que responde con errores HTTP 500. Al 20% se detectan los errores en la aplicación (cuadros rojos).

![Versión defectuosa al 20%](capturas/07-canary-falla.png)

Se aborta el rollout: el tráfico vuelve al 100% a la versión estable (v2) y el Rollout queda en estado `Degraded`.

`kubectl argo rollouts abort demo-canary -n canary`

![Abort](capturas/08-canary-abort.png)

Se revierte la especificación a la revisión estable:

`kubectl argo rollouts undo demo-canary -n canary`

![Undo](capturas/09-canary-undo.png)

## 5. Estrategia Blue-Green

### 5.1 Configuración

Dos servicios: `demo-bluegreen-active` (producción) y `demo-bluegreen-preview` (pruebas). Con `autoPromotionEnabled: false`, la nueva versión espera en preview hasta que se promueve a mano.

### 5.2 v1 activa

![BG v1](capturas/bg-01-v1.png)

### 5.3 v2 en preview (sin tráfico de producción)

![BG preview](capturas/bg-02-preview.png)

### 5.4 Promoción manual

![BG promote](capturas/bg-03-promote.png)

### 5.5 Rollback

![BG rollback](capturas/bg-04-rollback.png)

## 6. Conclusiones

- Canary limita el impacto de una versión defectuosa: solo el 20% de los usuarios la vio antes del rollback.
- Las pausas indefinidas y la promoción manual dan control sobre cada etapa.
- `abort` devuelve el tráfico a la versión estable de inmediato, y `undo` deja el Rollout en la última versión sana.
- Blue-Green permite probar la versión nueva completa en preview y cambiar todo el tráfico de una vez, con vuelta atrás rápida.
