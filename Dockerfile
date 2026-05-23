FROM golang:1.25.5

#set working directory
WORKDIR /go/src/app
#copy the source code
COPY . .
#EXPOSE the port
EXPOSE 8000
#Build the application
RUN go build -o main cmd/main.go
#Run the application
CMD ["./main"]