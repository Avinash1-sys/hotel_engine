package beds24

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"time"
)

type Client struct {
	apiKey     string
	propertyID int
	httpClient *http.Client
}

type AvailabilityRequest struct {
	APIKey      string `json:"apiKey"`
	PropertyID  int    `json:"propertyId"`
	StartDate   string `json:"startDate"`
	EndDate     string `json:"endDate"`
	RoomTypeIDs []int  `json:"roomTypeIds"`
}

type RoomAvailability struct {
	RoomTypeID int                       `json:"roomTypeId"`
	Days       map[string]int            `json:"days"` // "2025-06-01": available_count
	Prices     map[string]map[string]int `json:"prices"`
}

func NewClient(apiKey string, propertyID int) *Client {
	return &Client{
		apiKey:     apiKey,
		propertyID: propertyID,
		httpClient: &http.Client{Timeout: 10 * time.Second},
	}
}

func (c *Client) GetAvailability(startDate, endDate string, roomTypeIDs []int) ([]RoomAvailability, error) {
	reqBody := AvailabilityRequest{
		APIKey:      c.apiKey,
		PropertyID:  c.propertyID,
		StartDate:   startDate,
		EndDate:     endDate,
		RoomTypeIDs: roomTypeIDs,
	}
	jsonData, err := json.Marshal(reqBody)
	if err != nil {
		return nil, err
	}

	resp, err := c.httpClient.Post("https://api.beds24.com/v2/availability", "application/json", bytes.NewBuffer(jsonData))
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("beds24 API error: %d", resp.StatusCode)
	}

	var result []RoomAvailability
	if err := json.NewDecoder(resp.Body).Decode(&result); err != nil {
		return nil, err
	}
	return result, nil
}