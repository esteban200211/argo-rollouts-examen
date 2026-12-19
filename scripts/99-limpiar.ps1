# Elimina los recursos de la demo (no desinstala Argo Rollouts).
kubectl delete namespace canary bluegreen --ignore-not-found
