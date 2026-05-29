package handlers

import (
	"encoding/json"
	"net/http"
	"strconv"
	"time"
	"github.com/Avinash1-sys/ERP/backend/pkg/beds24"
)

type AvailabilityHandler struct {
	beds24Client *beds24.Client
}

func NewAvailabilityHandler(client *beds24.Client) *AvailabilityHandler {
	return &AvailabilityHandler{beds24Client: client}
}

type availabilityRequest struct {
	StartDate   string `json:"startDate"`
	EndDate     string `json:"endDate"`
	RoomTypeIDs []int  `json:"roomTypeIds"`
}

func (h *AvailabilityHandler) Get(w http.ResponseWriter, r *http.Request) {
	var req availabilityRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request", http.StatusBadRequest)
		return
	}

	// Validate dates
	_, err := time.Parse("2006-01-02", req.StartDate)
	if err != nil {
		http.Error(w, "Invalid startDate format (YYYY-MM-DD)", http.StatusBadRequest)
		return
	}
	_, err = time.Parse("2006-01-02", req.EndDate)
	if err != nil {
		http.Error(w, "Invalid endDate format (YYYY-MM-DD)", http.StatusBadRequest)
		return
	}

	avail, err := h.beds24Client.GetAvailability(req.StartDate, req.EndDate, req.RoomTypeIDs)
	if err != nil {
		http.Error(w, "Failed to fetch availability", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(avail)
}