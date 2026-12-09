# carnet-k8s-labs

Les labs du livre sur Kubernetes (CKAD et CKA). On y trouve :

- `carnet/` : le code de Carnet, la petite API de notes qui sert de fil rouge (Go, image Alpine) ;
- `setup.sh` : le script qui prépare chaque lab sur un cluster [kind](https://kind.sigs.k8s.io/) ;
- `labs/NN/` : les manifestes et les scénarios de chaque chapitre.

## Ce qu'il faut installer

| Outil | Version testée | Rôle |
|---|---|---|
| Docker | 29 | fait tourner les nœuds du cluster et construit les images |
| kind | 0.33 | crée un cluster Kubernetes dans des conteneurs Docker |
| kubectl | 1.37 | parle au cluster |

Prévoyez 4 Go de mémoire libre. Le code de Carnet se compile dans Docker : Go n'est pas nécessaire sur votre machine.

## Récupérer les labs

```sh
git clone https://github.com/enocktito/carnet-k8s-labs.git
cd carnet-k8s-labs
```

## Utilisation

```sh
./setup.sh 01             # le lab du chapitre 1 : cluster, namespace ch01, pod carnet-api
./setup.sh 01-panne4      # provoque la panne 4 du chapitre 1
./setup.sh 01-exercices   # prépare les exercices chronométrés du chapitre 1
./setup.sh 02             # le lab du chapitre 2
./setup.sh liste          # tous les scénarios disponibles
./verify.sh 01            # contrôle le lab du chapitre 1 après vos corrections
```

Les labs utilisent l'alias `k` et la variable `$do`, comme à l'examen :

```sh
alias k=kubectl
export do="--dry-run=client -o yaml"
```

`setup.sh` crée le cluster `kind` s'il n'existe pas, le redémarre s'il est arrêté, construit les images de Carnet et les copie sur les nœuds. Relancer `./setup.sh NN` remet le lab dans son état de départ : le namespace du chapitre est supprimé puis recréé.

## Le registry privé (chapitre 3 et suivants)

À partir du chapitre 3, `setup.sh` lance aussi un registry d'images privé, dans un container Docker nommé `registre`. Votre machine et les nodes du cluster le joignent à la même adresse, `localhost:5001`. Il demande un mot de passe :

| Utilisateur | Mot de passe | Sert à |
|---|---|---|
| `ci-carnet` | `carnet-ci` | le lab du chapitre 3 |
| `lab` | `lab123` | les exercices du chapitre 3 |

Le port 5001 doit être libre sur votre machine.

Pour tout effacer :

```sh
kind delete cluster
docker rm -f registre
```

## En cas de souci

- **Linux ancien ou WSL en cgroup v1** : `setup.sh` le détecte et autorise le kubelet à y tourner. Kubernetes 1.37 le refuse sinon.
- **Autre image de nœud** : `KIND_IMAGE=kindest/node:v1.37.0 ./setup.sh 01` choisit l'image des nœuds kind.
