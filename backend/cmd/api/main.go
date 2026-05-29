package main

import (
	"log"
	"net/http"
	"os"
	"github.com/joho/godotenv"
	"github.com/yourusername/hotel-engine/backend/internal/db"
	"github.com/yourusername/hotel-engine/backend/internal/handlers"
	"github.com/yourusername/hotel-engine/backend/pkg/beds24"
)

func main() {
	if err := godotenv.Load(); err != nil {
		log.Println("No .env file found, using system env")
	}

	// Database connection (optional now, but ready)
	dbURL := os.Getenv("DB_URL")
	if dbURL != "" {
		_, err := db.NewDB(dbURL)
		if err != nil {
			log.Printf("Warning: DB connection failed: %v", err)
		} else {
			log.Println("Database connected")
		}
	}

	apiKey := os.Getenv("BEDS24_API_KEY")
	propIDStr := os.Getenv("BEDS24_PROPERTY_ID")
	if apiKey == "" || propIDStr == "" {
		log.Fatal("BEDS24_API_KEY and BEDS24_PROPERTY_ID required")
	}
	propID, _ := strconv.Atoi(propIDStr)

	beds24Client := beds24.NewClient(apiKey, propID)
	availHandler := handlers.NewAvailabilityHandler(beds24Client)

	http.HandleFunc("POST /api/availability", availHandler.Get)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Printf("Server starting on :%s", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}