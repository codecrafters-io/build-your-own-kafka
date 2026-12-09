package main

import (
	"encoding/binary"
	"io"
	"log"
	"net"
)

var versions = []byte{0, 0, 5, 0, 18, 0, 0, 0, 4, 0, 0, 75, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 16, 0, 0, 0, 0, 0, 0, 11, 0, 0, 0, 0, 0, 0}

func serve(client net.Conn) {
	defer client.Close()
	for {
		header := make([]byte, 4)
		if _, err := io.ReadFull(client, header); err != nil {
			return
		}
		length := binary.BigEndian.Uint32(header)
		if length < 8 || length > 16*1024*1024 {
			return
		}
		request := make([]byte, length)
		if _, err := io.ReadFull(client, request); err != nil {
			return
		}
		version := int16(binary.BigEndian.Uint16(request[2:4]))
		body := versions
		if version < 0 || version > 4 {
			body = []byte{0, 35, 1, 0, 0, 0, 0, 0}
		}
		response := make([]byte, 8+len(body))
		binary.BigEndian.PutUint32(response, uint32(4+len(body)))
		copy(response[4:8], request[4:8])
		copy(response[8:], body)
		for len(response) > 0 {
			n, err := client.Write(response)
			if err != nil || n == 0 {
				return
			}
			response = response[n:]
		}
	}
}

func main() {
	listener, err := net.Listen("tcp", "127.0.0.1:9092")
	if err != nil {
		log.Fatal(err)
	}
	defer listener.Close()
	for {
		client, err := listener.Accept()
		if err != nil {
			log.Fatal(err)
		}
		serve(client)
	}
}
