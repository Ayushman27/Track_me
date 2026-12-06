#!/bin/bash

set -e

APP_DIR="/home/ubuntu/Track_me"
CONTAINER_NAME="track_me"
IMAGE_NAME="track_me"

echo "Starting Backend Deployment..."

cd "$APP_DIR"

if [ ! -f ".env" ]; then
    echo "ERROR: .env file not found!"
    exit 1
fi

echo "Stopping existing container..."
docker stop "$CONTAINER_NAME" 2>/dev/null || true
docker rm -f "$CONTAINER_NAME" 2>/dev/null || true

echo "Building Docker image..."
docker build -t "$IMAGE_NAME" ./server

echo "Starting container..."
docker run -d --name "$CONTAINER_NAME" -p 3000:3000 --restart=always --env-file .env "$IMAGE_NAME"

echo "Waiting for container to start..."
sleep 5

echo "Running containers:"
docker ps | grep "$CONTAINER_NAME" || true

echo "Deployment completed successfully!"
