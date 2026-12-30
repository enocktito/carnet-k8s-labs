// Carnet : une petite API de prise de notes, fil rouge du livre.
//
// Routes :
//
//	GET  /healthz       le processus répond (sonde de vie)
//	GET  /ready         l'API peut servir des requêtes (sonde de disponibilité)
//	GET  /notes         liste des notes, PAGE_SIZE par page (?page=2)
//	GET  /notes/{id}    une note
//	POST /notes         ajoute une note, corps JSON {"title": "...", "body": "..."}
//	GET  /notes/count   nombre de notes
//	POST /import        ajoute un lot de notes, corps JSON [{"title": "...", "body": "..."}],
//	                    réservé au porteur du token : en-tête Authorization: Bearer <API_TOKEN>
//	GET  /metrics       métriques au format Prometheus
//
// Options de la ligne de commande :
//
//	--port        port d'écoute (8080)
//	--log-format  text ou json (text)
//
// Variables d'environnement :
//
//	PAGE_SIZE  nombre de notes par page (20)
//	LOG_LEVEL  debug ou info (info)
//	API_TOKEN  token exigé par POST /import (sans cette variable, l'import est ouvert à tous)
//	CARNET_IMPORT_URL       adresse d'un export distant à importer régulièrement (aucune par défaut)
//	CARNET_IMPORT_INTERVAL  intervalle entre deux imports distants (1h)
//
// Fichier de configuration, lu au démarrage s'il existe : /etc/carnet/carnet.yaml
package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"
	"time"
)

// version est fixée à la compilation : go build -ldflags "-X main.version=1.0"
var version = "dev"

var debug = os.Getenv("LOG_LEVEL") == "debug"

var logJSON bool

// verifierConfig, si une version la définit, contrôle la configuration au démarrage.
var verifierConfig func() error

// commandes : sous-commandes en plus de l'API (par exemple carnet-api reindex).
var commandes = map[string]func() int{}

// avantEcoute, si une version la définit, s'exécute après le chargement des
// notes et avant l'ouverture du port.
var avantEcoute func(*carnet)

// routes, si une version la définit, peut ajouter ou remplacer des routes.
var routes func(map[string]http.HandlerFunc, *carnet)

func ecrire(niveau, msg string) {
	if logJSON {
		json.NewEncoder(os.Stdout).Encode(map[string]string{"level": niveau, "msg": msg})
		return
	}
	if niveau == "debug" {
		msg = "debug: " + msg
	}
	fmt.Println(msg)
}

func journal(format string, args ...any) { ecrire("info", fmt.Sprintf(format, args...)) }
func journalDebug(format string, args ...any) {
	if debug {
		ecrire("debug", fmt.Sprintf(format, args...))
	}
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
	port := flag.String("port", "8080", "port d'écoute")
	format := flag.String("log-format", "text", "format des journaux : text ou json")
	flag.Parse()
	logJSON = *format == "json"
	taillePage := entier("PAGE_SIZE", 20)

	journal("carnet-api %s starting", version)
	if verifierConfig != nil {
		if err := verifierConfig(); err != nil {
			journal("config: %v", err)
			os.Exit(1)
		}
	}
	if args := flag.Args(); len(args) > 0 {
		cmd, ok := commandes[args[0]]
		if !ok {
			journal("unknown command: %s", args[0])
			os.Exit(2)
		}
		os.Exit(cmd())
	}
	c := &carnet{}
	c.chargerDemo()
	journal("loading %d notes", c.total())
	if contenu, err := os.ReadFile("/etc/carnet/carnet.yaml"); err == nil {
		journalDebug("config file /etc/carnet/carnet.yaml: %d bytes", len(contenu))
	}
	token := os.Getenv("API_TOKEN")

	table := map[string]http.HandlerFunc{}
	table["GET /healthz"] = func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]string{"status": "ok"})
	}
	table["GET /ready"] = func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]string{"status": "ready"})
	}
	table["GET /notes"] = func(w http.ResponseWriter, r *http.Request) {
		num := 1
		if p, err := strconv.Atoi(r.URL.Query().Get("page")); err == nil && p > 0 {
			num = p
		}
		repondre(w, http.StatusOK, c.page(num, taillePage))
	}
	table["GET /notes/count"] = func(w http.ResponseWriter, r *http.Request) {
		repondre(w, http.StatusOK, map[string]int{"count": c.total()})
	}
	table["GET /notes/{id}"] = func(w http.ResponseWriter, r *http.Request) {
		id, err := strconv.Atoi(r.PathValue("id"))
		n, ok := c.lire(id)
		if err != nil || !ok {
			repondre(w, http.StatusNotFound, map[string]string{"error": "note not found"})
			return
		}
		repondre(w, http.StatusOK, n)
	}
	table["POST /notes"] = func(w http.ResponseWriter, r *http.Request) {
		var corps struct {
			Title string `json:"title"`
			Body  string `json:"body"`
		}
		if err := json.NewDecoder(r.Body).Decode(&corps); err != nil || corps.Title == "" {
			repondre(w, http.StatusBadRequest, map[string]string{"error": `expected {"title": "...", "body": "..."}`})
			return
		}
		n := c.ajouter(corps.Title, corps.Body)
		journalDebug("note %d created", n.ID)
		repondre(w, http.StatusCreated, n)
	}

	table["GET /metrics"] = func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/plain; version=0.0.4")
		fmt.Fprintf(w, "# HELP carnet_notes_total Nombre de notes enregistrées\n# TYPE carnet_notes_total gauge\ncarnet_notes_total %d\n", c.total())
	}

	table["POST /import"] = func(w http.ResponseWriter, r *http.Request) {
		recu := strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer ")
		if token != "" && recu != token {
			repondre(w, http.StatusUnauthorized, map[string]string{"error": "invalid token"})
			return
		}
		var lot []struct {
			Title string `json:"title"`
			Body  string `json:"body"`
		}
		if err := json.NewDecoder(r.Body).Decode(&lot); err != nil {
			repondre(w, http.StatusBadRequest, map[string]string{"error": `expected [{"title": "...", "body": "..."}]`})
			return
		}
		for _, n := range lot {
			c.ajouter(n.Title, n.Body)
		}
		journal("import: %d notes", len(lot))
		repondre(w, http.StatusAccepted, map[string]int{"imported": len(lot)})
	}

	if routes != nil {
		routes(table, c)
	}
	if url := os.Getenv("CARNET_IMPORT_URL"); url != "" {
		intervalle, err := time.ParseDuration(os.Getenv("CARNET_IMPORT_INTERVAL"))
		if err != nil || intervalle <= 0 {
			intervalle = time.Hour
		}
		go importerRegulierement(c, url, intervalle)
	}
	mux := http.NewServeMux()
	for motif, h := range table {
		mux.HandleFunc(motif, h)
	}
	if avantEcoute != nil {
		avantEcoute(c)
	}

	srv := &http.Server{Addr: ":" + *port, Handler: journaliser(mux), ReadHeaderTimeout: 5 * time.Second}

	// Kubernetes arrête un conteneur en lui envoyant SIGTERM : on termine
	// les requêtes en cours avant de quitter.
	arret, stop := signal.NotifyContext(context.Background(), syscall.SIGTERM, os.Interrupt)
	defer stop()
	go func() {
		<-arret.Done()
		journal("shutting down")
		ctx, annuler := context.WithTimeout(context.Background(), 10*time.Second)
		defer annuler()
		srv.Shutdown(ctx)
	}()

	journal("listening on :%s", *port)
	if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		journal("server stopped: %v", err)
		os.Exit(1)
	}
}

// journaliser écrit chaque requête dans les journaux quand LOG_LEVEL=debug.
func journaliser(h http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		journalDebug("%s %s", r.Method, r.URL.Path)
		h.ServeHTTP(w, r)
	})
}

// importerRegulierement télécharge l'export distant et ajoute ses notes, à
// chaque intervalle.
func importerRegulierement(c *carnet, url string, intervalle time.Duration) {
	// Pas de délai global : une erreur de DNS ou de connexion reste lisible.
	client := &http.Client{Transport: &http.Transport{
		DialContext:           (&net.Dialer{Timeout: 2 * time.Minute}).DialContext,
		TLSHandshakeTimeout:   10 * time.Second,
		ResponseHeaderTimeout: 30 * time.Second,
	}}
	for {
		time.Sleep(intervalle)
		if n, err := importerDepuis(client, c, url); err != nil {
			journal("import failed: %v", err)
		} else {
			journal("import: %d notes from %s", n, url)
		}
	}
}

func importerDepuis(client *http.Client, c *carnet, url string) (int, error) {
	rep, err := client.Get(url)
	if err != nil {
		return 0, err
	}
	defer rep.Body.Close()
	if rep.StatusCode != http.StatusOK {
		return 0, fmt.Errorf("GET %s: %s", url, rep.Status)
	}
	var lot []struct {
		Title string `json:"title"`
		Body  string `json:"body"`
	}
	if err := json.NewDecoder(rep.Body).Decode(&lot); err != nil {
		return 0, err
	}
	for _, n := range lot {
		c.ajouter(n.Title, n.Body)
	}
	return len(lot), nil
}
