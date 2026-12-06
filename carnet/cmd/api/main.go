// Carnet : une petite API de prise de notes, fil rouge du livre.
//
// Routes :
//
//	GET  /healthz       le processus répond (sonde de vie)
//	GET  /ready         l'API peut servir des requêtes (sonde de disponibilité)
//	GET  /notes/        liste des notes, PAGE_SIZE par page (?page=2)
//	POST /notes/        ajoute une note, corps JSON {"texte": "..."}
//	GET  /notes/count   nombre de notes
//
// Configuration par variables d'environnement :
//
//	PORT       port d'écoute (8080)
//	PAGE_SIZE  nombre de notes par page (20)
//	LOG_LEVEL  debug ou info (info)
package main

import (
	"context"
	"encoding/json"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"sync"
	"syscall"
	"time"
)

// version est fixée à la compilation : go build -ldflags "-X main.version=1.0"
var version = "dev"

type note struct {
	ID    int       `json:"id"`
	Texte string    `json:"texte"`
	Date  time.Time `json:"date"`
}

type carnet struct {
	mu    sync.Mutex
	notes []note
}

func (c *carnet) ajouter(texte string) note {
	c.mu.Lock()
	defer c.mu.Unlock()
	n := note{ID: len(c.notes) + 1, Texte: texte, Date: time.Now().UTC()}
	c.notes = append(c.notes, n)
	return n
}

func (c *carnet) page(num, taille int) []note {
	c.mu.Lock()
	defer c.mu.Unlock()
	debut := (num - 1) * taille
	if debut >= len(c.notes) {
		return []note{}
	}
	fin := min(debut+taille, len(c.notes))
	return append([]note(nil), c.notes[debut:fin]...)
}

func (c *carnet) total() int {
	c.mu.Lock()
	defer c.mu.Unlock()
	return len(c.notes)
}

func entier(nom string, defaut int) int {
	v, err := strconv.Atoi(os.Getenv(nom))
	if err != nil || v <= 0 {
		return defaut
	}
	return v
}

func repondre(w http.ResponseWriter, code int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	json.NewEncoder(w).Encode(v)
}

func main() {
	niveau := slog.LevelInfo
	if os.Getenv("LOG_LEVEL") == "debug" {
		niveau = slog.LevelDebug
	}
	log := slog.New(slog.NewTextHandler(os.Stdout, &slog.HandlerOptions{Level: niveau}))

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	taillePage := entier("PAGE_SIZE", 20)
	c := &carnet{}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]string{"etat": "ok"})
	})
	mux.HandleFunc("GET /ready", func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]string{"etat": "pret"})
	})
	mux.HandleFunc("GET /notes/", func(w http.ResponseWriter, r *http.Request) {
		num := 1
		if p, err := strconv.Atoi(r.URL.Query().Get("page")); err == nil && p > 0 {
			num = p
		}
		repondre(w, http.StatusOK, c.page(num, taillePage))
	})
	mux.HandleFunc("POST /notes/", func(w http.ResponseWriter, r *http.Request) {
		var corps struct {
			Texte string `json:"texte"`
		}
		if err := json.NewDecoder(r.Body).Decode(&corps); err != nil || corps.Texte == "" {
			repondre(w, http.StatusBadRequest, map[string]string{"erreur": `corps attendu : {"texte": "..."}`})
			return
		}
		n := c.ajouter(corps.Texte)
		log.Debug("note ajoutée", "id", n.ID)
		repondre(w, http.StatusCreated, n)
	})
	mux.HandleFunc("GET /notes/count", func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]int{"total": c.total()})
	})

	srv := &http.Server{Addr: ":" + port, Handler: mux, ReadHeaderTimeout: 5 * time.Second}

	// Kubernetes arrête un conteneur en lui envoyant SIGTERM : on termine
	// les requêtes en cours avant de quitter.
	arret, stop := signal.NotifyContext(context.Background(), syscall.SIGTERM, os.Interrupt)
	defer stop()
	go func() {
		<-arret.Done()
		log.Info("arrêt demandé, fin des requêtes en cours")
		ctx, annuler := context.WithTimeout(context.Background(), 10*time.Second)
		defer annuler()
		srv.Shutdown(ctx)
	}()

	log.Info("carnet-api démarre", "version", version, "port", port, "page_size", taillePage)
	if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		log.Error("le serveur s'est arrêté", "erreur", err)
		os.Exit(1)
	}
}
