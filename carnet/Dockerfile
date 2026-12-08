# Étape 1 : compiler
FROM golang:1.25 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -ldflags "-X main.version=${VERSION}" -o /carnet-api ./cmd/api

# Étape 2 : l'image finale, sans compilateur ni sources
FROM alpine:3.20
COPY --from=build /carnet-api /carnet-api
# Un utilisateur sans droits, pas root
USER 65532
EXPOSE 8080
ENTRYPOINT ["/carnet-api"]
CMD ["--port", "8080"]
