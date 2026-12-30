// Les quatre défauts de Carnet 1.0 étudiés au chapitre 5. Ce fichier
// s'ajoute au code commun de carnet/ quand setup.sh construit l'image du
// chapitre 5 :
//
//  1. GET /search garde le classement complet de chaque recherche dans un
//     cache qui n'est jamais vidé ;
//  2. l'index de recherche se construit en 45 s, avant l'ouverture du port ;
//  3. PUT /notes/{id} prend deux verrous, dans un ordre qui dépend de la
//     requête : deux écritures simultanées peuvent s'attendre pour toujours ;
//  4. POST /import est synchrone et occupe les 8 workers pendant 5 minutes.
package main

import (
	"encoding/json"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"
)

const nbWorkers = 8

var (
	workers = make(chan struct{}, nbWorkers) // un jeton par worker occupé

	verrouIndex sync.Mutex // protège l'index de recherche

	cacheMu sync.Mutex
	cache   = map[string][]float32{} // défaut 1 : jamais vidé
)

func init() {
	avantEcoute = construireIndex
	routes = ajouterRoutesDefauts
}

// défaut 2 : 45 secondes de construction, port encore fermé.
func construireIndex(c *carnet) {
	for pct := 0; pct < 100; pct += 10 {
		journal("building search index: %d%%", pct)
		time.Sleep(4500 * time.Millisecond)
	}
	journal("building search index: 100%%")
}

// avecWorker fait passer une requête par un des 8 workers.
func avecWorker(h http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		workers <- struct{}{}
		defer func() { <-workers }()
		h(w, r)
	}
}

func ajouterRoutesDefauts(table map[string]http.HandlerFunc, c *carnet) {
	// /healthz lit une note : elle passe par le verrou des notes.
	table["GET /healthz"] = func(w http.ResponseWriter, r *http.Request) {
		if _, ok := c.lire(1); !ok {
			repondre(w, http.StatusInternalServerError, map[string]string{"status": "no notes"})
			return
		}
		repondre(w, http.StatusOK, map[string]string{"status": "ok"})
	}
	// /ready ne passe pas par les workers : elle dit s'il en reste un de libre.
	table["GET /ready"] = func(w http.ResponseWriter, r *http.Request) {
		if len(workers) >= nbWorkers {
			repondre(w, http.StatusServiceUnavailable, map[string]string{"status": "busy"})
			return
		}
		repondre(w, http.StatusOK, map[string]string{"status": "ready"})
	}

	// défaut 1 : chaque recherche classe les 40 000 notes et garde tout.
	table["GET /search"] = avecWorker(func(w http.ResponseWriter, r *http.Request) {
		q := strings.ToLower(r.URL.Query().Get("q"))
		cacheMu.Lock()
		res, ok := cache[q]
		cacheMu.Unlock()
		if !ok {
			c.mu.Lock()
			res = make([]float32, len(c.notes)) // le score de chaque note
			for i, n := range c.notes {
				res[i] = score(n, q)
			}
			c.mu.Unlock()
			cacheMu.Lock()
			cache[q] = res
			cacheMu.Unlock()
		}
		var top []int
		for i, sc := range res {
			if sc > 0 && len(top) < 10 {
				top = append(top, i+1)
			}
		}
		repondre(w, http.StatusOK, map[string]any{"query": q, "ids": top})
	})

	// défaut 3 : deux verrous, pris dans un ordre qui dépend de la requête.
	table["PUT /notes/{id}"] = avecWorker(func(w http.ResponseWriter, r *http.Request) {
		id, err := strconv.Atoi(r.PathValue("id"))
		var corps struct {
			Title *string `json:"title"`
			Body  *string `json:"body"`
		}
		if err != nil || json.NewDecoder(r.Body).Decode(&corps) != nil {
			repondre(w, http.StatusBadRequest, map[string]string{"error": `expected {"title": "..."} or {"body": "..."}`})
			return
		}
		nom := "PUT " + r.URL.Path
		premier, second := &c.mu, &verrouIndex
		n1, n2 := "notes", "index"
		if corps.Title == nil { // corps seul : on met d'abord l'index à jour
			premier, second, n1, n2 = second, premier, n2, n1
		}
		premier.Lock()
		journal("%s acquired lock %s", nom, n1)
		time.Sleep(20 * time.Millisecond)
		journal("%s waiting for lock %s", nom, n2)
		second.Lock()
		if id >= 1 && id <= len(c.notes) {
			if corps.Title != nil {
				c.notes[id-1].Title = *corps.Title
			}
			if corps.Body != nil {
				c.notes[id-1].Body = *corps.Body
			}
		}
		second.Unlock()
		premier.Unlock()
		repondre(w, http.StatusOK, map[string]string{"status": "updated"})
	})

	// défaut 4 : l'import prend les 8 workers et ne rend la main qu'à la fin.
	table["POST /import"] = func(w http.ResponseWriter, r *http.Request) {
		var lot []struct {
			Title string `json:"title"`
			Body  string `json:"body"`
		}
		if err := json.NewDecoder(r.Body).Decode(&lot); err != nil {
			repondre(w, http.StatusBadRequest, map[string]string{"error": `expected [{"title": "...", "body": "..."}]`})
			return
		}
		for i := 0; i < nbWorkers; i++ {
			workers <- struct{}{}
		}
		journal("POST /import started: %d notes", len(lot))
		journal("workers busy: %d/%d", len(workers), nbWorkers)
		var wg sync.WaitGroup
		part := (len(lot) + nbWorkers - 1) / nbWorkers
		for i := 0; i < nbWorkers; i++ {
			debut, fin := i*part, min((i+1)*part, len(lot))
			wg.Add(1)
			go func() {
				defer wg.Done()
				for _, n := range lot[debut:min(fin, len(lot))] {
					c.ajouter(n.Title, n.Body)
					time.Sleep(60 * time.Millisecond) // vérification de chaque note
				}
			}()
		}
		wg.Wait()
		for i := 0; i < nbWorkers; i++ {
			<-workers
		}
		journal("POST /import done: %d notes", len(lot))
		repondre(w, http.StatusAccepted, map[string]int{"imported": len(lot)})
	}

	// les lectures passent aussi par les workers.
	table["GET /notes/{id}"] = avecWorker(func(w http.ResponseWriter, r *http.Request) {
		id, err := strconv.Atoi(r.PathValue("id"))
		n, ok := c.lire(id)
		if err != nil || !ok {
			repondre(w, http.StatusNotFound, map[string]string{"error": "note not found"})
			return
		}
		repondre(w, http.StatusOK, n)
	})
}

func score(n note, q string) float32 {
	if q == "" {
		return 0
	}
	if strings.Contains(strings.ToLower(n.Title), q) {
		return 2
	}
	if strings.Contains(strings.ToLower(n.Body), q) {
		return 1
	}
	return 0
}
