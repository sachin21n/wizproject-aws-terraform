FROM golang:1.19 AS build

WORKDIR /go/src/tasky
COPY . .
RUN go mod download
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o /go/src/tasky/tasky

FROM alpine:3.17.0 AS release

WORKDIR /app
COPY --from=build /go/src/tasky/tasky .
COPY --from=build /go/src/tasky/assets ./assets

COPY wizexercise.txt /app/wizexercise.txt

LABEL org.opencontainers.image.authors="Sachin Sharma" \
      org.opencontainers.image.title="Wiz Technical Exercise - Tasky" \
      org.opencontainers.image.description="Tasky application image created for the Wiz technical exercise"

EXPOSE 8080
ENTRYPOINT ["/app/tasky"]
