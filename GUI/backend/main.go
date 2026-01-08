package main

import (
	"log"
	"net/http"
	"os"
)

func main() {
	db, err := openDB()
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()

	s := &Server{db: db}

	mux := http.NewServeMux()

	// API
	mux.HandleFunc("/api/health", s.health)
	mux.HandleFunc("/api/queries", s.listQueries)
	mux.HandleFunc("/api/run", s.runQuery)

	mux.HandleFunc("/api/facts", func(w http.ResponseWriter, r *http.Request) {
		switch r.Method {
		case http.MethodGet:
			s.listFacts(w, r)
		case http.MethodPost:
			s.createFact(w, r)
		case http.MethodPut:
			s.updateFact(w, r)
		case http.MethodDelete:
			s.deleteFact(w, r)
		default:
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		}
	})

	// Dimension helpers (for dropdowns)
	mux.HandleFunc("/api/states", s.listStates)
	mux.HandleFunc("/api/areas", s.listAreas)
	mux.HandleFunc("/api/indicators", s.listIndicators)

	// Serve frontend static files
	frontendDir := "../frontend"
	mux.Handle("/", http.FileServer(http.Dir(frontendDir)))

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Println("Server running on http://localhost:" + port)
	log.Fatal(http.ListenAndServe(":"+port, withCORS(mux)))
}
