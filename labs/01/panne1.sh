# Chapitre 1 · panne 1 : la machine s'éteint, le nœud du cluster s'arrête
docker stop "$NOEUD_CP" >/dev/null
echo "Le nœud $NOEUD_CP est arrêté, comme après un redémarrage de la machine."
echo "Commencez par : kubectl get pods -n ch01"
