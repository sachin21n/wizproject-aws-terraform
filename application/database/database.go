package database

import (
	"context"
	"errors"
	"fmt"
	"os"
	"sync"
	"time"

	"go.mongodb.org/mongo-driver/mongo"
	"go.mongodb.org/mongo-driver/mongo/options"
)

var (
	Client *mongo.Client
	mu     sync.Mutex
)

func GetCollection(collectionName string) (*mongo.Collection, error) {
	mu.Lock()
	defer mu.Unlock()

	uri := os.Getenv("MONGODB_URI")
	if uri == "" {
		return nil, errors.New("MONGODB_URI environment variable is not configured")
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	if Client != nil {
		if err := Client.Ping(ctx, nil); err == nil {
			return Client.Database("go-mongodb").Collection(collectionName), nil
		}

		_ = Client.Disconnect(ctx)
		Client = nil
	}

	client, err := mongo.Connect(ctx, options.Client().ApplyURI(uri))
	if err != nil {
		return nil, fmt.Errorf("MongoDB connection failed: %w", err)
	}

	if err := client.Ping(ctx, nil); err != nil {
		_ = client.Disconnect(context.Background())
		return nil, fmt.Errorf("MongoDB is unavailable: %w", err)
	}

	Client = client
	fmt.Println("MongoDB connection established")

	return Client.Database("go-mongodb").Collection(collectionName), nil
}
